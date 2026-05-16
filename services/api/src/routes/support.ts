import express from "express";
import { z } from "zod";
import { createClient } from "@supabase/supabase-js";
import { RealtimeEmitter } from "../app";

const router = express.Router();

// Support schemas
const createTicketSchema = z.object({
  userId: z.string().uuid(),
  subject: z.string().min(3).max(200),
  category: z.enum(["general", "transaction", "account", "technical", "feature"]),
  priority: z.enum(["low", "medium", "high"]).default("medium"),
  description: z.string().optional(),
});

const sendMessageSchema = z.object({
  ticketId: z.string().uuid(),
  senderId: z.string().uuid(),
  senderType: z.enum(["customer", "admin"]),
  message: z.string().min(1).max(1000),
});

const updateTicketSchema = z.object({
  status: z.enum(["open", "pending", "closed"]).optional(),
  priority: z.enum(["low", "medium", "high"]).optional(),
  adminNote: z.string().optional(),
});

// Create support ticket
router.post("/tickets", async (req, res) => {
  try {
    const parsed = createTicketSchema.safeParse(req.body);
    if (!parsed.success) {
      return res.status(400).json({ error: parsed.error.flatten() });
    }

    const { userId, subject, category, priority, description } = parsed.data;
    
    const supabase = createClient(
      process.env.SUPABASE_URL!,
      process.env.SUPABASE_SERVICE_ROLE!
    );

    const { data, error } = await supabase
      .from("support_tickets")
      .insert({
        user_id: userId,
        subject,
        category,
        priority,
        description,
        status: "open",
      })
      .select()
      .single();

    if (error) {
      return res.status(500).json({ error: error.message });
    }

    // Send notification to admins
    await notifyAdmins("New support ticket created", {
      ticketId: data.id,
      subject,
      category,
      priority,
    });

    res.status(201).json(data);
  } catch (error) {
    console.error("Create ticket error:", error);
    res.status(500).json({ error: "Failed to create support ticket" });
  }
});

// Get user tickets
router.get("/tickets", async (req, res) => {
  try {
    const schema = z.object({
      userId: z.string().uuid(),
      status: z.enum(["open", "pending", "closed"]).optional(),
      page: z.coerce.number().min(1).default(1),
      limit: z.coerce.number().min(1).max(50).default(20),
    });

    const parsed = schema.safeParse(req.query);
    if (!parsed.success) {
      return res.status(400).json({ error: parsed.error.flatten() });
    }

    const { userId, status, page, limit } = parsed.data;
    
    const supabase = createClient(
      process.env.SUPABASE_URL!,
      process.env.SUPABASE_SERVICE_ROLE!
    );

    let query = supabase
      .from("support_tickets")
      .select("*", { count: "exact" })
      .eq("user_id", userId)
      .order("created_at", { ascending: false })
      .range((page - 1) * limit, page * limit - 1);

    if (status) {
      query = query.eq("status", status);
    }

    const { data, error, count } = await query;
    
    if (error) {
      return res.status(500).json({ error: error.message });
    }

    res.json({
      tickets: data || [],
      pagination: {
        page,
        limit,
        total: count || 0,
        totalPages: Math.ceil((count || 0) / limit),
      },
    });
  } catch (error) {
    console.error("Get tickets error:", error);
    res.status(500).json({ error: "Failed to fetch support tickets" });
  }
});

// Get ticket details with messages
router.get("/tickets/:id", async (req, res) => {
  try {
    const ticketId = req.params.id;
    
    const supabase = createClient(
      process.env.SUPABASE_URL!,
      process.env.SUPABASE_SERVICE_ROLE!
    );

    // Get ticket details
    const { data: ticket, error: ticketError } = await supabase
      .from("support_tickets")
      .select("*")
      .eq("id", ticketId)
      .single();

    if (ticketError) {
      return res.status(404).json({ error: "Ticket not found" });
    }

    // Get messages
    const { data: messages, error: messagesError } = await supabase
      .from("support_messages")
      .select("*")
      .eq("ticket_id", ticketId)
      .order("created_at", { ascending: true });

    if (messagesError) {
      return res.status(500).json({ error: messagesError.message });
    }

    res.json({
      ticket,
      messages: messages || [],
    });
  } catch (error) {
    console.error("Get ticket details error:", error);
    res.status(500).json({ error: "Failed to fetch ticket details" });
  }
});

// Send message
router.post("/messages", async (req, res) => {
  try {
    const parsed = sendMessageSchema.safeParse(req.body);
    if (!parsed.success) {
      return res.status(400).json({ error: parsed.error.flatten() });
    }

    const { ticketId, senderId, senderType, message } = parsed.data;
    
    const supabase = createClient(
      process.env.SUPABASE_URL!,
      process.env.SUPABASE_SERVICE_ROLE!
    );

    // Verify ticket exists and user has access
    const { data: ticket, error: ticketError } = await supabase
      .from("support_tickets")
      .select("*")
      .eq("id", ticketId)
      .single();

    if (ticketError) {
      return res.status(404).json({ error: "Ticket not found" });
    }

    if (senderType === "customer" && ticket.user_id !== senderId) {
      return res.status(403).json({ error: "Access denied" });
    }

    const { data, error } = await supabase
      .from("support_messages")
      .insert({
        ticket_id: ticketId,
        sender_id: senderId,
        sender_type: senderType,
        message,
      })
      .select()
      .single();

    if (error) {
      return res.status(500).json({ error: error.message });
    }

    // Update ticket last activity
    await supabase
      .from("support_tickets")
      .update({ updated_at: new Date().toISOString() })
      .eq("id", ticketId);

    // Send real-time notification
    await notifyMessageUpdate(ticketId, data);

    res.status(201).json(data);
  } catch (error) {
    console.error("Send message error:", error);
    res.status(500).json({ error: "Failed to send message" });
  }
});

// Update ticket
router.patch("/tickets/:id", async (req, res) => {
  try {
    const ticketId = req.params.id;
    const parsed = updateTicketSchema.safeParse(req.body);
    
    if (!parsed.success) {
      return res.status(400).json({ error: parsed.error.flatten() });
    }

    const updates = parsed.data;
    
    const supabase = createClient(
      process.env.SUPABASE_URL!,
      process.env.SUPABASE_SERVICE_ROLE!
    );

    const { data, error } = await supabase
      .from("support_tickets")
      .update(updates)
      .eq("id", ticketId)
      .select()
      .single();

    if (error) {
      return res.status(500).json({ error: error.message });
    }

    // Send notification about status change
    if (updates.status) {
      await notifyTicketStatusChange(ticketId, updates.status);
    }

    res.json(data);
  } catch (error) {
    console.error("Update ticket error:", error);
    res.status(500).json({ error: "Failed to update ticket" });
  }
});

// Get admin support stats
router.get("/admin/stats", async (req, res) => {
  try {
    const supabase = createClient(
      process.env.SUPABASE_URL!,
      process.env.SUPABASE_SERVICE_ROLE!
    );

    // Get ticket counts by status
    const { data: statusCounts } = await supabase
      .from("support_tickets")
      .select("status")
      .then(({ data }) => {
        const counts = data?.reduce((acc, ticket) => {
          acc[ticket.status] = (acc[ticket.status] || 0) + 1;
          return acc;
        }, {} as Record<string, number>) || {};
        return { data: counts };
      });

    // Get ticket counts by category
    const { data: categoryCounts } = await supabase
      .from("support_tickets")
      .select("category")
      .then(({ data }) => {
        const counts = data?.reduce((acc, ticket) => {
          acc[ticket.category] = (acc[ticket.category] || 0) + 1;
          return acc;
        }, {} as Record<string, number>) || {};
        return { data: counts };
      });

    // Get average response time
    const { data: responseTimeData } = await supabase
      .from("support_tickets")
      .select("created_at, updated_at")
      .eq("status", "closed");

    const avgResponseTime = calculateAverageResponseTime(responseTimeData as any[]);

    res.json({
      statusCounts: statusCounts || {},
      categoryCounts: categoryCounts || {},
      avgResponseTime,
      totalTickets: Object.values(statusCounts || {}).reduce((sum, count) => sum + count, 0),
    });
  } catch (error) {
    console.error("Admin stats error:", error);
    res.status(500).json({ error: "Failed to fetch admin stats" });
  }
});

// Helper functions
async function notifyAdmins(title: string, data: any) {
  // This would send notifications to admin users
  console.log("Admin notification:", title, data);
  
  // Could integrate with email, push notifications, or real-time updates
}

async function notifyMessageUpdate(ticketId: string, message: any) {
  // Send real-time notification about new message
  console.log("Message update:", ticketId, message);
  
  // Could use WebSocket or other real-time mechanism
}

async function notifyTicketStatusChange(ticketId: string, status: string) {
  // Send notification about ticket status change
  console.log("Ticket status change:", ticketId, status);
  
  // Could send email or push notification
}

function calculateAverageResponseTime(tickets: any[]): number {
  if (tickets.length === 0) return 0;
  
  const totalMinutes = tickets.reduce((sum, ticket) => {
    const created = new Date(ticket.created_at);
    const updated = new Date(ticket.updated_at);
    const diffMinutes = (updated.getTime() - created.getTime()) / (1000 * 60);
    return sum + diffMinutes;
  }, 0);
  
  return Math.round(totalMinutes / tickets.length);
}

export default router;
