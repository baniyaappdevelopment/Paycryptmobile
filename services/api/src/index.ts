import { createServer } from "http";
import { Server, Socket } from "socket.io";
import { createApp } from "./app";

interface RealtimeEmitter {
  emit: (event: string, payload: unknown) => void;
  to: (room: string) => RealtimeEmitter;
}

let socketServer: Server;

const realtime: RealtimeEmitter = {
  emit: (_event: string, _payload: unknown) => {
    if (socketServer) socketServer.emit(_event, _payload);
  },
  to: (room: string): RealtimeEmitter => ({
    emit: (event: string, payload: unknown) => {
      if (socketServer) socketServer.to(room).emit(event, payload);
    },
    to: (nestedRoom: string) => realtime.to(nestedRoom),
  }),
};

const app = createApp(realtime);
const httpServer = createServer(app);

// Enhanced Socket.IO configuration with proper CORS
socketServer = new Server(httpServer, {
  cors: {
    origin: [
      "http://localhost:3000", // Admin panel
      "http://localhost:3001", // API itself
      process.env.ADMIN_URL || "http://localhost:3000",
    ],
    methods: ["GET", "POST"],
    credentials: true,
  },
  transports: ['websocket', 'polling'],
});

realtime.emit = (event: string, payload: unknown) => {
  socketServer.emit(event, payload);
};

const PORT = Number(process.env.PORT ?? 4500);

socketServer.on("connection", (socket: Socket) => {
  console.log(`Client connected: ${socket.id}`);
  
  // Send initial connection message
  socket.emit("connected", { 
    message: "PayCrypt realtime connected",
    timestamp: new Date().toISOString(),
  });

  // Handle admin room connections
  socket.on("join_admin", () => {
    socket.join("admin_room");
    console.log(`Admin ${socket.id} joined admin room`);
    socket.emit("admin_joined", { message: "Joined admin room" });
  });

  // Handle customer room connections
  socket.on("join_customer", (userId: string) => {
    socket.join(`customer_${userId}`);
    console.log(`Customer ${userId} connected: ${socket.id}`);
    socket.emit("customer_joined", { message: "Joined customer room" });
  });

  // Handle disconnection
  socket.on("disconnect", () => {
    console.log(`Client disconnected: ${socket.id}`);
  });

  // Handle real-time metrics requests
  socket.on("request_metrics", async () => {
    try {
      // This would be implemented to fetch current metrics
      // For now, we'll emit a placeholder
      socket.emit("metrics_update", {
        totalRequests: 0,
        pendingCount: 0,
        queuedCount: 0,
        paidCount: 0,
        failedCount: 0,
        totalUsdtVolume: 0,
        activeUsers: 0,
        recentActivity: [],
      });
    } catch (error) {
      socket.emit("error", { message: "Failed to fetch metrics" });
    }
  });
});

// Periodic metrics broadcast
setInterval(() => {
  socketServer.to("admin_room").emit("heartbeat", {
    timestamp: new Date().toISOString(),
    message: "Server heartbeat",
  });
}, 30000); // Every 30 seconds

httpServer.listen(PORT, () => {
  console.log(`🚀 PayCrypt API running on port ${PORT}`);
  console.log(`📡 Socket.IO server enabled`);
  console.log(`🔗 Admin panel should connect to: http://localhost:${PORT}`);
});
