import "dotenv/config";
import express from "express";
import cors from "cors";
import multer from "multer";
import { z } from "zod";
import { createClient } from "@supabase/supabase-js";
import analyticsRouter from "./routes/analytics";
import supportRouter from "./routes/support";
import walletRouter from "./routes/wallet";

export type RealtimeEmitter = {
  emit: (event: string, payload: unknown) => void;
  to: (room: string) => RealtimeEmitter;
};

type WalletConfigPayload = {
  walletAddress?: string;
  walletSendLink?: string;
  qrImageUrl?: string;
};

const SUPABASE_URL = process.env.SUPABASE_URL ?? "";
const SUPABASE_SERVICE_ROLE = process.env.SUPABASE_SERVICE_ROLE ?? "";
const ADMIN_TOKEN = process.env.ADMIN_TOKEN ?? "change-me-admin-token";
const TRUST_WALLET_ADDRESS = process.env.TRUST_WALLET_ADDRESS ?? "";
const TRUST_WALLET_SEND_LINK = process.env.TRUST_WALLET_SEND_LINK ?? "";
const CHAINSCAN_API_URL = process.env.CHAINSCAN_API_URL ?? "https://api.bscscan.com/api";
const CHAINSCAN_API_KEY = process.env.CHAINSCAN_API_KEY ?? "";
const CHAINSCAN_NETWORK = process.env.CHAINSCAN_NETWORK ?? "ethereum";
const CHAIN_TOKEN_SYMBOL = process.env.CHAIN_TOKEN_SYMBOL ?? "USDT";
const TRONSCAN_API_URL = process.env.TRONSCAN_API_URL ?? "https://apilist.tronscanapi.com/api/transaction-info";
const TRON_USDT_CONTRACT = process.env.TRON_USDT_CONTRACT ?? "TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t";
const RECEIPTS_BUCKET = process.env.RECEIPTS_BUCKET ?? "receipts";
const ONESIGNAL_APP_ID = process.env.ONESIGNAL_APP_ID ?? "";
const ONESIGNAL_REST_API_KEY = process.env.ONESIGNAL_REST_API_KEY ?? "";

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE);
const upload = multer({ storage: multer.memoryStorage() });

const sellSchema = z.object({
  userId: z.string().uuid(),
  usdtAmount: z.number().positive(),
  walletTxHash: z.string().min(10).optional(),
  payoutMode: z.enum(["UPI", "IMPS", "RTGS"]),
  upiId: z.string().optional(),
  accountNumber: z.string().optional(),
  bankName: z.string().min(2),
  accountType: z.enum(["SAVINGS", "CURRENT"]),
  ifscCode: z.string().min(5),
  branchName: z.string().min(2),
  fullName: z.string().min(2),
  phone: z.string().min(8),
  telegramId: z.string().min(2),
  receiptUrl: z.string().url().optional(),
  referralCode: z.string().trim().min(4).max(20).optional(),
});

const registerPushSchema = z.object({
  userId: z.string().uuid(),
  token: z.string().min(8),
  platform: z.enum(["android", "ios", "web"]),
});

const walletConfigSchema = z.object({
  walletAddress: z.string().optional(),
  walletSendLink: z.string().optional(),
  qrImageUrl: z.string().optional(),
});

function makeReferralCode() {
  return `PC${Math.random().toString(36).slice(2, 8).toUpperCase()}`;
}

async function ensureProfile(userId: string) {
  const { data: existing } = await supabase.from("profiles").select("id, referral_code").eq("id", userId).maybeSingle();
  if (existing) return existing;

  let code = makeReferralCode();
  for (let i = 0; i < 5; i += 1) {
    const { error } = await supabase.from("profiles").insert({ id: userId, role: "customer", referral_code: code });
    if (!error) return { id: userId, referral_code: code };
    code = makeReferralCode();
  }

  throw new Error("Failed to create profile.");
}

function isTronAddress(address: string) {
  return /^T[1-9A-HJ-NP-Za-km-z]{33}$/.test(address);
}

async function verifyTrustWalletUsdtOnTron(txHash: string, expectedAmount: number) {
  const query = new URL(TRONSCAN_API_URL);
  query.searchParams.set("hash", txHash);
  if (CHAINSCAN_API_KEY) {
    query.searchParams.set("apiKey", CHAINSCAN_API_KEY);
  }

  const response = await fetch(query.toString(), {
    headers: CHAINSCAN_API_KEY ? { "X-API-Key": CHAINSCAN_API_KEY } : undefined,
  });
  const payload = (await response.json()) as {
    confirmed?: boolean;
    contractRet?: string;
    trc20TransferInfo?: Array<{
      contract_address?: string;
      symbol?: string;
      to_address?: string;
      to_address_tag?: string;
      quant?: string;
      amount_str?: string;
      decimals?: number;
    }>;
  };

  if (payload.confirmed === false || payload.contractRet === "REVERT") {
    return { ok: false, reason: "TRON transaction is not confirmed or reverted." };
  }

  const transfers = payload.trc20TransferInfo ?? [];
  const hit = transfers.find((row) => {
    const toAddress = (row.to_address ?? row.to_address_tag ?? "").trim();
    const symbol = (row.symbol ?? "").toUpperCase();
    const contract = (row.contract_address ?? "").trim();
    return (
      toAddress === TRUST_WALLET_ADDRESS &&
      symbol === CHAIN_TOKEN_SYMBOL.toUpperCase() &&
      (!TRON_USDT_CONTRACT || contract === TRON_USDT_CONTRACT)
    );
  });

  if (!hit) {
    return { ok: false, reason: "No TRC20 USDT transfer to configured wallet found in this tx." };
  }

  const decimals = Number(hit.decimals ?? 6);
  const parsedAmount =
    hit.amount_str != null && hit.amount_str !== ""
      ? Number(hit.amount_str)
      : Number(hit.quant ?? "0") / 10 ** decimals;

  if (!Number.isFinite(parsedAmount) || parsedAmount < expectedAmount) {
    return { ok: false, reason: `On-chain amount ${parsedAmount} is below expected ${expectedAmount}.` };
  }

  return { ok: true, amount: parsedAmount, txHash, chain: "tron" };
}

async function verifyTrustWalletUsdtOnEvm(txHash: string, expectedAmount: number) {
  const normalizedWallet = TRUST_WALLET_ADDRESS.toLowerCase();
  const query = new URL(CHAINSCAN_API_URL);
  query.searchParams.set("module", "account");
  query.searchParams.set("action", "tokentx");
  query.searchParams.set("address", normalizedWallet);
  query.searchParams.set("sort", "desc");
  query.searchParams.set("page", "1");
  query.searchParams.set("offset", "100");
  query.searchParams.set("network", CHAINSCAN_NETWORK);
  if (CHAINSCAN_API_KEY) {
    query.searchParams.set("apikey", CHAINSCAN_API_KEY);
    query.searchParams.set("apiKey", CHAINSCAN_API_KEY);
  }

  const response = await fetch(query.toString(), {
    headers: CHAINSCAN_API_KEY ? { "X-API-Key": CHAINSCAN_API_KEY } : undefined,
  });
  const payload = (await response.json()) as { result?: Array<Record<string, string>> };
  const rows = payload.result ?? [];

  const hit = rows.find(
    (row) =>
      (row.hash ?? "").toLowerCase() === txHash.toLowerCase() &&
      (row.to ?? "").toLowerCase() === normalizedWallet &&
      (row.tokenSymbol ?? "").toUpperCase() === CHAIN_TOKEN_SYMBOL.toUpperCase(),
  );

  if (!hit) return { ok: false, reason: "Tx hash not found for configured wallet." };

  const decimals = Number(hit.tokenDecimal ?? "6");
  const amount = Number(hit.value ?? "0") / 10 ** decimals;
  if (amount < expectedAmount) {
    return { ok: false, reason: `On-chain amount ${amount} is below expected ${expectedAmount}.` };
  }

  return { ok: true, amount, txHash: hit.hash, chain: "evm" };
}

async function verifyTrustWalletUsdt(txHash: string, expectedAmount: number) {
  if (!TRUST_WALLET_ADDRESS) {
    return { ok: false, reason: "TRUST_WALLET_ADDRESS is missing." };
  }
  if (!CHAINSCAN_API_KEY) {
    return { ok: false, reason: "CHAINSCAN_API_KEY is missing." };
  }

  if (isTronAddress(TRUST_WALLET_ADDRESS)) {
    return verifyTrustWalletUsdtOnTron(txHash, expectedAmount);
  }

  return verifyTrustWalletUsdtOnEvm(txHash, expectedAmount);
}

async function notifyUser(userId: string, title: string, message: string) {
  if (!ONESIGNAL_APP_ID || !ONESIGNAL_REST_API_KEY) return;

  const { data: tokens } = await supabase.from("device_tokens").select("token").eq("user_id", userId);
  const playerIds = (tokens ?? []).map((t) => t.token);
  if (!playerIds.length) return;

  await fetch("https://onesignal.com/api/v1/notifications", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Basic ${ONESIGNAL_REST_API_KEY}`,
    },
    body: JSON.stringify({
      app_id: ONESIGNAL_APP_ID,
      include_player_ids: playerIds,
      headings: { en: title },
      contents: { en: message },
    }),
  });
}

async function createReferralEventIfEligible(requestId: string) {
  const { data: req } = await supabase
    .from("sell_requests")
    .select("id, user_id, referral_owner_id")
    .eq("id", requestId)
    .maybeSingle();

  if (!req?.referral_owner_id || req.user_id === req.referral_owner_id) return;

  await supabase.from("referral_events").insert({
    referrer_id: req.referral_owner_id,
    referred_user_id: req.user_id,
    sell_request_id: req.id,
    reward_status: "pending",
  });
}

function isAdminAuthorized(authHeader: string | undefined) {
  return authHeader === `Bearer ${ADMIN_TOKEN}`;
}

async function logVerificationEvent(sellRequestId: string, eventType: string, message: string) {
  await supabase.from("verification_events").insert({
    sell_request_id: sellRequestId,
    event_type: eventType,
    message,
  });
}

export function createApp(emitter?: RealtimeEmitter) {
  const app = express();
  app.use(cors());
  app.use(express.json({ limit: "5mb" }));

  const fallbackEmitter: RealtimeEmitter = {
  emit: () => undefined,
  to: () => fallbackEmitter,
};
const io: RealtimeEmitter = emitter ?? fallbackEmitter;

  app.get("/health", (_req, res) => res.json({ ok: true }));
  app.get("/api/public-config", (_req, res) =>
    res.json({
      trustWalletAddress: TRUST_WALLET_ADDRESS,
      trustWalletSendLink: TRUST_WALLET_SEND_LINK,
    }),
  );

  app.post("/api/profile/bootstrap", async (req, res) => {
    const schema = z.object({ userId: z.string().uuid() });
    const parsed = schema.safeParse(req.body);
    if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

    try {
      const profile = await ensureProfile(parsed.data.userId);
      return res.json(profile);
    } catch (e) {
      return res.status(500).json({ error: (e as Error).message });
    }
  });

  app.post("/api/push/register", async (req, res) => {
    const parsed = registerPushSchema.safeParse(req.body);
    if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

    const { error } = await supabase.from("device_tokens").upsert(parsed.data, { onConflict: "user_id,token" });
    if (error) return res.status(500).json({ error: error.message });

    return res.status(201).json({ ok: true });
  });

  app.post("/api/upload-receipt", upload.single("receipt"), async (req, res) => {
    const userId = String(req.body.userId ?? "");
    if (!userId || !req.file) return res.status(400).json({ error: "userId and receipt file are required." });

    const path = `${userId}/${Date.now()}-${req.file.originalname}`;
    const { error } = await supabase.storage
      .from(RECEIPTS_BUCKET)
      .upload(path, req.file.buffer, { contentType: req.file.mimetype, upsert: false });

    if (error) return res.status(500).json({ error: error.message });

    const { data } = supabase.storage.from(RECEIPTS_BUCKET).getPublicUrl(path);
    return res.json({ path, publicUrl: data.publicUrl });
  });

  app.post("/api/sell-requests", async (req, res) => {
    const parsed = sellSchema.safeParse(req.body);
    if (!parsed.success) {
      return res.status(400).json({ error: parsed.error.flatten() });
    }

    await ensureProfile(parsed.data.userId);

    let referralOwnerId: string | null = null;
    if (parsed.data.referralCode) {
      const { data: refProfile } = await supabase
        .from("profiles")
        .select("id")
        .eq("referral_code", parsed.data.referralCode.toUpperCase())
        .maybeSingle();
      referralOwnerId = refProfile?.id ?? null;
    }

    const queueReleaseAt = new Date(Date.now() + 30 * 60 * 1000).toISOString();
    const payload = {
      user_id: parsed.data.userId,
      usdt_amount: parsed.data.usdtAmount,
      wallet_tx_hash: parsed.data.walletTxHash,
      payout_mode: parsed.data.payoutMode,
      upi_id: parsed.data.upiId,
      account_number: parsed.data.accountNumber,
      bank_name: parsed.data.bankName,
      account_type: parsed.data.accountType,
      ifsc_code: parsed.data.ifscCode,
      branch_name: parsed.data.branchName,
      full_name: parsed.data.fullName,
      phone: parsed.data.phone,
      telegram_id: parsed.data.telegramId,
      receipt_url: parsed.data.receiptUrl,
      referral_code_used: parsed.data.referralCode?.toUpperCase() ?? null,
      referral_owner_id: referralOwnerId,
      status: "pending_txn",
      queue_release_at: queueReleaseAt,
    };

    const { data, error } = await supabase.from("sell_requests").insert(payload).select("*").single();
    if (error) return res.status(500).json({ error: error.message });

    if (data.wallet_tx_hash) {
      const verification = await verifyTrustWalletUsdt(data.wallet_tx_hash, Number(data.usdt_amount));
      if (verification.ok) {
        const { data: updated } = await supabase
          .from("sell_requests")
          .update({
            status: "verified",
            txn_verified_at: new Date().toISOString(),
            tx_verification_source: `auto-${verification.chain}`,
            admin_note: `Auto-verified ${verification.amount} ${CHAIN_TOKEN_SYMBOL}`,
          })
          .eq("id", data.id)
          .select("*")
          .single();

        if (updated?.id) {
          await logVerificationEvent(updated.id, "auto_verified", `Auto verified ${verification.amount} ${CHAIN_TOKEN_SYMBOL}`);
          io.emit("sell_request_updated", updated);
          return res.status(201).json(updated);
        }
      } else {
        if (data.id) {
          await logVerificationEvent(data.id, "auto_verify_failed", verification.reason ?? "Unknown verification failure.");
        }
        await supabase
          .from("sell_requests")
          .update({
            admin_note: `Auto verify skipped: ${verification.reason}`,
            tx_verification_source: "auto-failed",
          })
          .eq("id", data.id);
      }
    }

    io.emit("sell_request_created", data);
    return res.status(201).json(data);
  });

  app.get("/api/queue", async (_req, res) => {
    const { data, error } = await supabase
      .from("sell_requests")
      .select("*")
      .in("status", ["pending_txn", "queued", "verified", "paid", "failed"])
      .order("created_at", { ascending: true });

    if (error) return res.status(500).json({ error: error.message });
    return res.json(data);
  });

  app.get("/api/referrals/:userId", async (req, res) => {
    const { data: profile, error: pErr } = await supabase
      .from("profiles")
      .select("id, referral_code")
      .eq("id", req.params.userId)
      .maybeSingle();
    if (pErr) return res.status(500).json({ error: pErr.message });
    if (!profile) return res.status(404).json({ error: "Profile not found" });

    const { data: events, error: eErr } = await supabase
      .from("referral_events")
      .select("id, reward_status, created_at, sell_request_id")
      .eq("referrer_id", req.params.userId)
      .order("created_at", { ascending: false });
    if (eErr) return res.status(500).json({ error: eErr.message });

    return res.json({ referralCode: profile.referral_code, events: events ?? [] });
  });

  app.get("/api/admin/metrics", async (req, res) => {
    if (!isAdminAuthorized(req.headers.authorization)) {
      return res.status(401).json({ error: "Unauthorized" });
    }

    const { data, error } = await supabase.from("sell_requests").select("status, usdt_amount, user_id");
    if (error) return res.status(500).json({ error: error.message });
    const rows = data ?? [];

    const countBy = (status: string) => rows.filter((r) => r.status === status).length;
    const totalUsdtVolume = rows.reduce((sum, r) => sum + Number(r.usdt_amount ?? 0), 0);
    const activeUsers = new Set(rows.map((r) => r.user_id)).size;

    return res.json({
      totalRequests: rows.length,
      pendingCount: countBy("pending_txn"),
      queuedCount: countBy("queued"),
      paidCount: countBy("paid"),
      failedCount: countBy("failed"),
      totalUsdtVolume,
      activeUsers,
    });
  });

  app.get("/api/admin/users", async (req, res) => {
    if (!isAdminAuthorized(req.headers.authorization)) {
      return res.status(401).json({ error: "Unauthorized" });
    }

    const { data, error } = await supabase.from("profiles").select("*").order("created_at", { ascending: false });
    if (error) return res.status(500).json({ error: error.message });
    return res.json(data);
  });

  app.post("/api/admin/users", async (req, res) => {
    if (!isAdminAuthorized(req.headers.authorization)) {
      return res.status(401).json({ error: "Unauthorized" });
    }

    const schema = z.object({
      email: z.string().email(),
      password: z.string().min(8),
      full_name: z.string().min(2),
      phone: z.string().min(5).optional(),
      telegram_id: z.string().optional(),
      role: z.string().default("customer"),
    });
    const parsed = schema.safeParse(req.body);
    if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

    const { data: authUser, error: authError } = await supabase.auth.admin.createUser({
      email: parsed.data.email,
      password: parsed.data.password,
      email_confirm: true,
    });
    if (authError || !authUser.user) {
      return res.status(500).json({ error: authError?.message ?? "Unable to create auth user" });
    }

    const { data, error } = await supabase
      .from("profiles")
      .insert({
        id: authUser.user.id,
        full_name: parsed.data.full_name,
        phone: parsed.data.phone,
        telegram_id: parsed.data.telegram_id,
        role: parsed.data.role,
      })
      .select("*")
      .single();
    if (error) return res.status(500).json({ error: error.message });
    return res.status(201).json(data);
  });

  app.patch("/api/admin/users/:id", async (req, res) => {
    if (!isAdminAuthorized(req.headers.authorization)) {
      return res.status(401).json({ error: "Unauthorized" });
    }

    const schema = z.object({
      full_name: z.string().optional(),
      phone: z.string().optional(),
      telegram_id: z.string().optional(),
      role: z.string().optional(),
    });
    const parsed = schema.safeParse(req.body);
    if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

    const { data, error } = await supabase.from("profiles").update(parsed.data).eq("id", req.params.id).select("*").single();
    if (error) return res.status(500).json({ error: error.message });
    return res.json(data);
  });

  app.delete("/api/admin/users/:id", async (req, res) => {
    if (!isAdminAuthorized(req.headers.authorization)) {
      return res.status(401).json({ error: "Unauthorized" });
    }
    const { error: authError } = await supabase.auth.admin.deleteUser(req.params.id);
    if (authError) return res.status(500).json({ error: authError.message });

    const { error } = await supabase.from("profiles").delete().eq("id", req.params.id);
    if (error) return res.status(500).json({ error: error.message });
    return res.json({ ok: true });
  });

  app.get("/api/admin/wallet-config", async (req, res) => {
    if (!isAdminAuthorized(req.headers.authorization)) {
      return res.status(401).json({ error: "Unauthorized" });
    }
    const { data, error } = await supabase.from("admin_wallet_config").select("*").limit(1).maybeSingle();
    if (error) {
      if ((error as { code?: string }).code === "42P01") {
        return res.json({ walletAddress: TRUST_WALLET_ADDRESS, walletSendLink: TRUST_WALLET_SEND_LINK, qrImageUrl: "" });
      }
      return res.status(500).json({ error: error.message });
    }
    return res.json(data ?? {});
  });

  app.post("/api/admin/wallet-config", async (req, res) => {
    if (!isAdminAuthorized(req.headers.authorization)) {
      return res.status(401).json({ error: "Unauthorized" });
    }
    const parsed = walletConfigSchema.safeParse(req.body as WalletConfigPayload);
    if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

    const { data, error } = await supabase
      .from("admin_wallet_config")
      .upsert({ id: 1, ...parsed.data, updated_at: new Date().toISOString() })
      .select("*")
      .single();
    if (error) {
      if ((error as { code?: string }).code === "42P01") {
        return res.status(400).json({ error: "Run latest Supabase migration to enable wallet config table." });
      }
      return res.status(500).json({ error: error.message });
    }
    return res.json(data);
  });

  app.get("/api/admin/requests", async (req, res) => {
    if (!isAdminAuthorized(req.headers.authorization)) {
      return res.status(401).json({ error: "Unauthorized" });
    }

    const { data, error } = await supabase
      .from("sell_requests")
      .select("*")
      .order("created_at", { ascending: false });

    if (error) return res.status(500).json({ error: error.message });
    return res.json(data);
  });

  app.get("/api/admin/requests/:id/history", async (req, res) => {
    if (!isAdminAuthorized(req.headers.authorization)) {
      return res.status(401).json({ error: "Unauthorized" });
    }
    const { data, error } = await supabase
      .from("verification_events")
      .select("*")
      .eq("sell_request_id", req.params.id)
      .order("created_at", { ascending: false });
    if (error) return res.status(500).json({ error: error.message });
    return res.json(data ?? []);
  });

  app.post("/api/admin/requests/:id/auto-verify", async (req, res) => {
    if (!isAdminAuthorized(req.headers.authorization)) {
      return res.status(401).json({ error: "Unauthorized" });
    }

    const requestId = req.params.id;
    if (!requestId) return res.status(400).json({ error: "Missing request id." });

    const { data: row, error: rowError } = await supabase
      .from("sell_requests")
      .select("id, wallet_tx_hash, usdt_amount")
      .eq("id", requestId)
      .single();
    if (rowError) return res.status(500).json({ error: rowError.message });

    if (!row.wallet_tx_hash) {
      await logVerificationEvent(requestId, "manual_auto_failed", "No tx hash on request.");
      await supabase
        .from("sell_requests")
        .update({ admin_note: "Auto verify failed: No tx hash on request.", tx_verification_source: "manual-auto-failed" })
        .eq("id", requestId);
      return res.status(400).json({ error: "No tx hash on request." });
    }

    const result = await verifyTrustWalletUsdt(row.wallet_tx_hash, Number(row.usdt_amount));
    if (!result.ok) {
      await logVerificationEvent(requestId, "manual_auto_failed", result.reason ?? "Unknown verification failure.");
      await supabase
        .from("sell_requests")
        .update({
          admin_note: `Auto verify failed: ${result.reason}`,
          tx_verification_source: "manual-auto-failed",
        })
        .eq("id", requestId);
      return res.status(400).json(result);
    }

    const { data, error } = await supabase
      .from("sell_requests")
      .update({
        status: "verified",
        txn_verified_at: new Date().toISOString(),
        tx_verification_source: `manual-auto-${result.chain}`,
        admin_note: `Chain verified ${result.amount} ${CHAIN_TOKEN_SYMBOL}`,
      })
      .eq("id", requestId)
      .select("*")
      .single();

    if (error) return res.status(500).json({ error: error.message });

    if (data.id) {
      await logVerificationEvent(data.id, "manual_auto_verified", `Chain verified ${result.amount} ${CHAIN_TOKEN_SYMBOL}`);
    }
    io.emit("sell_request_updated", data);
    await notifyUser(data.user_id, "USDT Verified", "Your transfer is verified and moved into payout queue.");
    return res.json(data);
  });

  app.post("/api/admin/requests/:id/status", async (req, res) => {
    if (!isAdminAuthorized(req.headers.authorization)) {
      return res.status(401).json({ error: "Unauthorized" });
    }

    const schema = z.object({
      status: z.enum(["failed", "verified", "queued", "paid"]),
      adminNote: z.string().optional(),
    });
    const parsed = schema.safeParse(req.body);
    if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

    const patch: Record<string, unknown> = {
      status: parsed.data.status,
      admin_note: parsed.data.adminNote ?? null,
    };
    if (parsed.data.status === "verified") {
      patch.txn_verified_at = new Date().toISOString();
      patch.tx_verification_source = "admin-manual";
    }

    const { data, error } = await supabase
      .from("sell_requests")
      .update(patch)
      .eq("id", req.params.id)
      .select("*")
      .single();

    if (error) return res.status(500).json({ error: error.message });

    await logVerificationEvent(data.id, "status_changed", `Status changed to ${data.status}`);
    
    // Enhanced real-time emissions
    io.emit("request_updated", data);
    io.emit("sell_request_updated", data);
    io.to("admin_room").emit("admin_request_update", {
      action: "status_change",
      requestId: data.id,
      newStatus: data.status,
      timestamp: new Date().toISOString(),
    });
    io.to(`customer_${data.user_id}`).emit("customer_request_update", {
      requestId: data.id,
      status: data.status,
      adminNote: data.admin_note,
      timestamp: new Date().toISOString(),
    });

    if (data.status === "paid") {
      await createReferralEventIfEligible(data.id);
      await notifyUser(data.user_id, "Payout Sent", "Your payout has been dispatched successfully.");
      io.to(`customer_${data.user_id}`).emit("payment_completed", {
        requestId: data.id,
        message: "Your payout has been dispatched successfully.",
        timestamp: new Date().toISOString(),
      });
    }

    if (data.status === "failed") {
      await notifyUser(data.user_id, "Payment Failed", "Request marked failed. Please create a new request.");
      io.to(`customer_${data.user_id}`).emit("payment_failed", {
        requestId: data.id,
        message: "Request marked failed. Please create a new request.",
        timestamp: new Date().toISOString(),
      });
    }

    return res.json(data);
  });

  // Register new routes
  app.use("/api", analyticsRouter);
  app.use("/api/support", supportRouter);
  app.use("/api/wallet", walletRouter);

  return app;
}
