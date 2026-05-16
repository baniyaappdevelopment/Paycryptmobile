import express from "express";
import { z } from "zod";
import { createClient } from "@supabase/supabase-js";
import { RealtimeEmitter } from "../app";

const router = express.Router();

// Wallet configuration schemas
const updateWalletConfigSchema = z.object({
  walletAddress: z.string().optional(),
  walletSendLink: z.string().url().optional(),
  qrImageUrl: z.string().url().optional(),
});

// Get wallet configuration
router.get("/config", async (req, res) => {
  try {
    const supabase = createClient(
      process.env.SUPABASE_URL!,
      process.env.SUPABASE_SERVICE_ROLE!
    );

    const { data, error } = await supabase
      .from("admin_wallet_config")
      .select("*")
      .eq("id", 1)
      .single();

    if (error && error.code !== 'PGRST116') {
      return res.status(500).json({ error: error.message });
    }

    // Return default config if not found
    const config = data || {
      wallet_address: process.env.TRUST_WALLET_ADDRESS || "",
      wallet_send_link: process.env.TRUST_WALLET_SEND_LINK || "",
      qr_image_url: "",
    };

    res.json(config);
  } catch (error) {
    console.error("Get wallet config error:", error);
    res.status(500).json({ error: "Failed to fetch wallet configuration" });
  }
});

// Update wallet configuration (admin only)
router.put("/config", async (req, res) => {
  try {
    const parsed = updateWalletConfigSchema.safeParse(req.body);
    if (!parsed.success) {
      return res.status(400).json({ error: parsed.error.flatten() });
    }

    const updates = parsed.data;
    
    const supabase = createClient(
      process.env.SUPABASE_URL!,
      process.env.SUPABASE_SERVICE_ROLE!
    );

    const { data, error } = await supabase
      .from("admin_wallet_config")
      .upsert({
        id: 1,
        ...updates,
        updated_at: new Date().toISOString(),
      })
      .select()
      .single();

    if (error) {
      return res.status(500).json({ error: error.message });
    }

    res.json(data);
  } catch (error) {
    console.error("Update wallet config error:", error);
    res.status(500).json({ error: "Failed to update wallet configuration" });
  }
});

// Generate QR code for wallet address
router.post("/generate-qr", async (req, res) => {
  try {
    const schema = z.object({
      walletAddress: z.string().min(1),
      size: z.coerce.number().min(100).max(500).default(200),
      format: z.enum(["png", "svg", "jpg"]).default("png"),
    });

    const parsed = schema.safeParse(req.body);
    if (!parsed.success) {
      return res.status(400).json({ error: parsed.error.flatten() });
    }

    const { walletAddress, size, format } = parsed.data;

    // Generate QR code (would use a QR code library)
    const qrCodeUrl = `https://api.qrserver.com/v1/create-qr-code/?size=${size}x${size}&data=${encodeURIComponent(walletAddress)}&format=${format}`;

    res.json({
      qrCodeUrl,
      walletAddress,
      size,
      format,
    });
  } catch (error) {
    console.error("Generate QR error:", error);
    res.status(500).json({ error: "Failed to generate QR code" });
  }
});

// Validate wallet address
router.post("/validate", async (req, res) => {
  try {
    const schema = z.object({
      walletAddress: z.string().min(1),
      network: z.enum(["ethereum", "bsc", "polygon", "tron"]).default("ethereum"),
    });

    const parsed = schema.safeParse(req.body);
    if (!parsed.success) {
      return res.status(400).json({ error: parsed.error.flatten() });
    }

    const { walletAddress, network } = parsed.data;

    // Validate address format based on network
    const validation = validateWalletAddress(walletAddress, network);

    res.json(validation);
  } catch (error) {
    console.error("Validate wallet error:", error);
    res.status(500).json({ error: "Failed to validate wallet address" });
  }
});

// Get wallet balance
router.get("/balance", async (req, res) => {
  try {
    const schema = z.object({
      walletAddress: z.string().min(1),
      network: z.enum(["ethereum", "bsc", "polygon", "tron"]).default("ethereum"),
      token: z.string().default("USDT"),
    });

    const parsed = schema.safeParse(req.query);
    if (!parsed.success) {
      return res.status(400).json({ error: parsed.error.flatten() });
    }

    const { walletAddress, network, token } = parsed.data;

    // Get balance from blockchain API
    const balance = await getWalletBalance(walletAddress, network, token);

    res.json(balance);
  } catch (error) {
    console.error("Get balance error:", error);
    res.status(500).json({ error: "Failed to fetch wallet balance" });
  }
});

// Get transaction history
router.get("/transactions", async (req, res) => {
  try {
    const schema = z.object({
      walletAddress: z.string().min(1),
      network: z.enum(["ethereum", "bsc", "polygon", "tron"]).default("ethereum"),
      limit: z.coerce.number().min(1).max(100).default(20),
      page: z.coerce.number().min(1).default(1),
    });

    const parsed = schema.safeParse(req.query);
    if (!parsed.success) {
      return res.status(400).json({ error: parsed.error.flatten() });
    }

    const { walletAddress, network, limit, page } = parsed.data;

    // Get transactions from blockchain API
    const transactions = await getTransactionHistory(walletAddress, network, limit, page);

    res.json(transactions);
  } catch (error) {
    console.error("Get transactions error:", error);
    res.status(500).json({ error: "Failed to fetch transaction history" });
  }
});

// Helper functions
function validateWalletAddress(address: string, network: string): any {
  const validators = {
    ethereum: (addr: string) => /^0x[a-fA-F0-9]{40}$/.test(addr),
    bsc: (addr: string) => /^0x[a-fA-F0-9]{40}$/.test(addr),
    polygon: (addr: string) => /^0x[a-fA-F0-9]{40}$/.test(addr),
    tron: (addr: string) => /^T[a-zA-Z1-9]{33}$/.test(addr),
  };

  const isValid = validators[network as keyof typeof validators](address);
  
  return {
    isValid,
    network,
    address,
    format: isValid ? `${network} address format is valid` : `Invalid ${network} address format`,
  };
}

async function getWalletBalance(address: string, network: string, token: string): Promise<any> {
  // This would integrate with blockchain APIs like:
  // - Etherscan for Ethereum/BSC/Polygon
  // - TronScan for Tron
  // - Web3 libraries for direct blockchain interaction
  
  try {
    // Mock implementation - replace with actual API calls
    const mockBalances = {
      ethereum: { balance: "0.5", usdValue: "1500.00" },
      bsc: { balance: "1250.75", usdValue: "1250.75" },
      polygon: { balance: "750.25", usdValue: "750.25" },
      tron: { balance: "2000.00", usdValue: "2000.00" },
    };

    return {
      address,
      network,
      token,
      balance: mockBalances[network as keyof typeof mockBalances]?.balance || "0",
      usdValue: mockBalances[network as keyof typeof mockBalances]?.usdValue || "0",
      timestamp: new Date().toISOString(),
    };
  } catch (error) {
    throw new Error(`Failed to fetch balance for ${network}: ${error}`);
  }
}

async function getTransactionHistory(address: string, network: string, limit: number, page: number): Promise<any> {
  // This would integrate with blockchain APIs to fetch transaction history
  
  try {
    // Mock implementation - replace with actual API calls
    const mockTransactions = Array.from({ length: limit }, (_, index) => ({
      hash: `0x${Math.random().toString(16).substr(2, 64)}`,
      from: address,
      to: `0x${Math.random().toString(16).substr(2, 40)}`,
      value: (Math.random() * 1000).toFixed(6),
      timestamp: new Date(Date.now() - Math.random() * 30 * 24 * 60 * 60 * 1000).toISOString(),
      status: Math.random() > 0.1 ? "success" : "pending",
      blockNumber: Math.floor(Math.random() * 1000000),
      gasUsed: Math.floor(Math.random() * 100000),
    }));

    return {
      address,
      network,
      transactions: mockTransactions,
      pagination: {
        page,
        limit,
        total: 1000, // Mock total
        totalPages: Math.ceil(1000 / limit),
      },
    };
  } catch (error) {
    throw new Error(`Failed to fetch transactions for ${network}: ${error}`);
  }
}

export default router;
