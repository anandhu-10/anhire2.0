import * as admin from "firebase-admin";
import {onRequest} from "firebase-functions/v2/https";
import express, {Request, Response, NextFunction} from "express";
import cors from "cors";

admin.initializeApp();
const db = admin.firestore();

interface AuthenticatedUser {
  uid: string;
  email: string;
  name: string;
  role: string;
  status: string;
}

interface AuthedRequest extends Request {
  authUser?: AuthenticatedUser;
}

const app = express();
app.use(cors({origin: true}));
app.use(express.json());

/**
 * Verifies Firebase Auth ID token and loads the trusted user record from Firestore.
 * Never trusts role or status supplied by the client.
 */
async function authenticate(
  req: AuthedRequest,
  res: Response,
  next: NextFunction,
): Promise<void> {
  try {
    const authHeader = req.headers.authorization || "";
    if (!authHeader.startsWith("Bearer ")) {
      res.status(401).json({error: "Missing or invalid Authorization header."});
      return;
    }

    const idToken = authHeader.slice(7).trim();
    const decoded = await admin.auth().verifyIdToken(idToken);
    const userSnap = await db.collection("users").doc(decoded.uid).get();

    if (!userSnap.exists) {
      res.status(403).json({error: "User record not found in Firestore."});
      return;
    }

    const data = userSnap.data() || {};
    req.authUser = {
      uid: decoded.uid,
      email: String(data.email || decoded.email || ""),
      name: String(data.name || decoded.name || ""),
      role: String(data.role || ""),
      status: String(data.status || ""),
    };
    next();
  } catch (err) {
    res.status(401).json({error: `Authentication failed: ${String(err)}`});
  }
}

function requireAdmin(
  req: AuthedRequest,
  res: Response,
  next: NextFunction,
): void {
  const user = req.authUser;
  if (!user || user.role !== "admin" || user.status !== "active") {
    res.status(403).json({error: "Admin access required."});
    return;
  }
  next();
}

// Health check
app.get("/health", (_req: Request, res: Response) => {
  res.json({status: "ok", service: "anhire-portal-api"});
});

// ============================================================================
// ADMIN: Teacher Approval Management
// ============================================================================
app.post(
  "/admin/teachers/review",
  authenticate,
  requireAdmin,
  async (req: AuthedRequest, res: Response) => {
    try {
      const adminUser = req.authUser!;
      const teacherId = String(req.body?.teacherId || "").trim();
      const action = String(req.body?.action || "").trim().toLowerCase();
      const reason = String(req.body?.reason || "").trim();

      if (!teacherId) {
        res.status(400).json({error: "teacherId is required."});
        return;
      }

      const statusMap: Record<string, string> = {
        approve: "approved",
        reject: "rejected",
        suspend: "suspended",
        reactivate: "approved",
      };

      const nextStatus = statusMap[action];
      if (!nextStatus) {
        res.status(400).json({
          error: "Invalid action. Must be approve, reject, suspend, or reactivate.",
        });
        return;
      }

      const userRef = db.collection("users").doc(teacherId);
      const userSnap = await userRef.get();
      if (!userSnap.exists || userSnap.data()?.role !== "teacher") {
        res.status(404).json({error: "Teacher account not found."});
        return;
      }

      const now = admin.firestore.FieldValue.serverTimestamp();
      const userUpdate: Record<string, unknown> = {
        status: nextStatus,
        updatedAt: now,
      };
      const reqUpdate: Record<string, unknown> = {
        status: nextStatus,
      };

      if (nextStatus === "approved") {
        userUpdate.approvedBy = adminUser.uid;
        userUpdate.approvedAt = now;
        reqUpdate.approvedBy = adminUser.uid;
        reqUpdate.approvedAt = now;
      }
      if (reason) {
        reqUpdate.rejectionReason = reason;
      }

      const batch = db.batch();
      batch.set(userRef, userUpdate, {merge: true});
      batch.set(
        db.collection("teacher_requests").doc(teacherId),
        reqUpdate,
        {merge: true},
      );
      await batch.commit();

      // Mirror verified role/status to Firebase Auth custom claims
      await admin.auth().setCustomUserClaims(teacherId, {
        role: "teacher",
        status: nextStatus,
      });

      res.json({
        success: true,
        teacherId,
        status: nextStatus,
        approvedBy: nextStatus === "approved" ? adminUser.uid : undefined,
      });
    } catch (err) {
      res.status(500).json({error: `Failed to review teacher: ${String(err)}`});
    }
  },
);

// ============================================================================
// ADMIN: User Management (Activate/Deactivate, Permissions)
// ============================================================================
app.post(
  "/admin/users/manage",
  authenticate,
  requireAdmin,
  async (req: AuthedRequest, res: Response) => {
    try {
      const adminUser = req.authUser!;
      const targetUid = String(req.body?.targetUid || "").trim();
      const nextStatus = req.body?.status
        ? String(req.body.status).trim().toLowerCase()
        : undefined;
      const permissions = Array.isArray(req.body?.permissions)
        ? req.body.permissions.map((p: unknown) => String(p))
        : undefined;

      if (!targetUid) {
        res.status(400).json({error: "targetUid is required."});
        return;
      }

      if (targetUid === adminUser.uid && nextStatus && nextStatus !== "active") {
        res.status(400).json({
          error: "Admins cannot deactivate or suspend their own account.",
        });
        return;
      }

      const allowedStatuses = new Set([
        "active",
        "approved",
        "rejected",
        "suspended",
        "deactivated",
        "pending",
      ]);

      if (nextStatus && !allowedStatuses.has(nextStatus)) {
        res.status(400).json({error: "Invalid account status."});
        return;
      }

      const targetRef = db.collection("users").doc(targetUid);
      const targetSnap = await targetRef.get();
      if (!targetSnap.exists) {
        res.status(404).json({error: "Target user not found."});
        return;
      }

      const targetRole = String(targetSnap.data()?.role || "");
      const updates: Record<string, unknown> = {
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      };
      if (nextStatus) {
        updates.status = nextStatus;
      }
      if (permissions !== undefined) {
        updates.permissions = permissions;
      }

      await targetRef.set(updates, {merge: true});

      if (targetRole === "teacher" && nextStatus) {
        await db
          .collection("teacher_requests")
          .doc(targetUid)
          .set({status: nextStatus}, {merge: true});
      }

      if (nextStatus) {
        await admin.auth().setCustomUserClaims(targetUid, {
          role: targetRole,
          status: nextStatus,
        });
      }

      res.json({success: true, targetUid, updates});
    } catch (err) {
      res.status(500).json({error: `Failed to update user: ${String(err)}`});
    }
  },
);

// ============================================================================
// ADMIN: Question Bank Approval & Publishing
// ============================================================================
app.post(
  "/admin/questions/review",
  authenticate,
  requireAdmin,
  async (req: AuthedRequest, res: Response) => {
    try {
      const adminUser = req.authUser!;
      const questionId = String(req.body?.questionId || "").trim();
      const status = String(req.body?.status || "").trim().toLowerCase();

      const allowed = new Set(["approved", "rejected", "published", "draft"]);
      if (!questionId || !allowed.has(status)) {
        res.status(400).json({error: "Valid questionId and status required."});
        return;
      }

      const qRef = db.collection("question_bank").doc(questionId);
      const qSnap = await qRef.get();
      if (!qSnap.exists) {
        res.status(404).json({error: "Question not found."});
        return;
      }

      await qRef.set(
        {
          status,
          reviewedBy: adminUser.uid,
          reviewedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        {merge: true},
      );

      res.json({success: true, questionId, status});
    } catch (err) {
      res.status(500).json({error: `Failed to review question: ${String(err)}`});
    }
  },
);

// ============================================================================
// LIVE CLASSROOM: Start, End, Join (Capacity Enforced), Leave
// ============================================================================
app.post(
  "/classes/start",
  authenticate,
  async (req: AuthedRequest, res: Response) => {
    try {
      const user = req.authUser!;
      const classId = String(req.body?.classId || "").trim();
      if (!classId) {
        res.status(400).json({error: "classId is required."});
        return;
      }

      const classRef = db.collection("classes").doc(classId);
      const classSnap = await classRef.get();
      if (!classSnap.exists) {
        res.status(404).json({error: "Class not found."});
        return;
      }

      const data = classSnap.data()!;
      const isAuthorizedTeacher =
        user.role === "teacher" &&
        (user.status === "approved" || user.status === "active") &&
        data.teacherId === user.uid;
      const isAdmin = user.role === "admin" && user.status === "active";

      if (!isAuthorizedTeacher && !isAdmin) {
        res.status(403).json({error: "Only the assigned teacher or admin can start this class."});
        return;
      }

      if (data.status === "cancelled" || data.status === "completed") {
        res.status(400).json({error: `Cannot start a ${data.status} class.`});
        return;
      }

      const meetingId = String(data.meetingId || `anhire-class-${classId}`);
      await classRef.set(
        {
          status: "live",
          meetingId,
          startedAt: data.startedAt || admin.firestore.FieldValue.serverTimestamp(),
        },
        {merge: true},
      );

      res.json({success: true, classId, status: "live", meetingId});
    } catch (err) {
      res.status(500).json({error: `Failed to start class: ${String(err)}`});
    }
  },
);

app.post(
  "/classes/end",
  authenticate,
  async (req: AuthedRequest, res: Response) => {
    try {
      const user = req.authUser!;
      const classId = String(req.body?.classId || "").trim();
      if (!classId) {
        res.status(400).json({error: "classId is required."});
        return;
      }

      const classRef = db.collection("classes").doc(classId);
      const classSnap = await classRef.get();
      if (!classSnap.exists) {
        res.status(404).json({error: "Class not found."});
        return;
      }

      const data = classSnap.data()!;
      const isAuthorizedTeacher =
        user.role === "teacher" &&
        (user.status === "approved" || user.status === "active") &&
        data.teacherId === user.uid;
      const isAdmin = user.role === "admin" && user.status === "active";

      if (!isAuthorizedTeacher && !isAdmin) {
        res.status(403).json({error: "Only the assigned teacher or admin can end this class."});
        return;
      }

      const now = new Date();
      await classRef.set(
        {
          status: "completed",
          endedAt: admin.firestore.Timestamp.fromDate(now),
          activeParticipantsCount: 0,
        },
        {merge: true},
      );

      // Close open attendance records and calculate duration
      const openAttendance = await db
        .collection("attendance")
        .where("classId", "==", classId)
        .get();

      const batch = db.batch();
      for (const doc of openAttendance.docs) {
        const att = doc.data();
        if (!att.leftAt) {
          const joinedAt = att.joinedAt?.toDate ? att.joinedAt.toDate() : now;
          const duration = Math.max(
            0,
            Math.floor((now.getTime() - joinedAt.getTime()) / 1000),
          );
          batch.set(
            doc.ref,
            {
              leftAt: admin.firestore.Timestamp.fromDate(now),
              duration,
            },
            {merge: true},
          );
        }
      }

      const participantsSnap = await classRef.collection("participants").get();
      for (const p of participantsSnap.docs) {
        batch.delete(p.ref);
      }

      await batch.commit();
      res.json({success: true, classId, status: "completed"});
    } catch (err) {
      res.status(500).json({error: `Failed to end class: ${String(err)}`});
    }
  },
);

app.post(
  "/classes/join",
  authenticate,
  async (req: AuthedRequest, res: Response) => {
    try {
      const user = req.authUser!;
      const classId = String(req.body?.classId || "").trim();
      if (!classId) {
        res.status(400).json({error: "classId is required."});
        return;
      }

      const classRef = db.collection("classes").doc(classId);

      const result = await db.runTransaction(async (tx) => {
        const classSnap = await tx.get(classRef);
        if (!classSnap.exists) {
          throw {status: 404, message: "Class not found."};
        }

        const data = classSnap.data()!;
        const isTeacherOwner =
          user.role === "teacher" &&
          (user.status === "approved" || user.status === "active") &&
          data.teacherId === user.uid;
        const isAdmin = user.role === "admin" && user.status === "active";
        const isStudent =
          user.role === "student" && user.status === "active";

        if (!isTeacherOwner && !isAdmin && !isStudent) {
          throw {status: 403, message: "Your account is not permitted to join classes."};
        }

        if (isStudent) {
          if (data.status !== "live") {
            throw {status: 400, message: "This class is not currently live."};
          }

          // Verify student enrollment in subject
          const enrollmentId = `${data.subjectId}_${user.uid}`;
          const enrollSnap = await tx.get(
            db.collection("enrollments").doc(enrollmentId),
          );
          if (!enrollSnap.exists || enrollSnap.data()?.status !== "active") {
            throw {
              status: 403,
              message: "You are not enrolled in this subject.",
            };
          }
        }

        const participantRef = classRef.collection("participants").doc(user.uid);
        const existingPart = await tx.get(participantRef);

        const maxParticipants = Number(data.maxParticipants || 50);
        const currentParticipants = await tx.get(
          classRef.collection("participants"),
        );
        const activeCount = currentParticipants.size;

        // Enforce participant capacity on trusted backend
        if (!existingPart.exists && !isTeacherOwner && !isAdmin) {
          if (activeCount >= maxParticipants) {
            throw {
              status: 409,
              message: `Classroom is at full capacity (${maxParticipants} participants).`,
            };
          }
        }

        const now = admin.firestore.FieldValue.serverTimestamp();
        tx.set(
          participantRef,
          {
            uid: user.uid,
            name: user.name || user.email,
            role: user.role,
            isMuted: !isTeacherOwner,
            isCameraOn: isTeacherOwner,
            canSpeak: true,
            joinedAt: now,
          },
          {merge: true},
        );

        const nextCount = existingPart.exists ? activeCount : activeCount + 1;
        tx.set(classRef, {activeParticipantsCount: nextCount}, {merge: true});

        if (isStudent) {
          const attendanceRef = db
            .collection("attendance")
            .doc(`${classId}_${user.uid}`);
          tx.set(
            attendanceRef,
            {
              classId,
              subjectId: data.subjectId || "",
              teacherId: data.teacherId || "",
              studentId: user.uid,
              studentName: user.name || user.email,
              joinedAt: now,
              leftAt: null,
              duration: 0,
            },
            {merge: true},
          );
        }

        return {
          meetingId: String(data.meetingId || `anhire-class-${classId}`),
          meetingProvider: String(data.meetingProvider || "jitsi"),
          activeParticipantsCount: nextCount,
          maxParticipants,
        };
      });

      res.json({success: true, ...result});
    } catch (err: unknown) {
      const customErr = err as {status?: number; message?: string};
      if (customErr?.status && customErr?.message) {
        res.status(customErr.status).json({error: customErr.message});
        return;
      }
      res.status(500).json({error: `Failed to join class: ${String(err)}`});
    }
  },
);

app.post(
  "/classes/leave",
  authenticate,
  async (req: AuthedRequest, res: Response) => {
    try {
      const user = req.authUser!;
      const classId = String(req.body?.classId || "").trim();
      if (!classId) {
        res.status(400).json({error: "classId is required."});
        return;
      }

      const classRef = db.collection("classes").doc(classId);
      const participantRef = classRef.collection("participants").doc(user.uid);
      const attendanceRef = db
        .collection("attendance")
        .doc(`${classId}_${user.uid}`);

      const now = new Date();
      await db.runTransaction(async (tx) => {
        const partSnap = await tx.get(participantRef);
        const currentParticipants = await tx.get(
          classRef.collection("participants"),
        );
        const attSnap = await tx.get(attendanceRef);

        if (partSnap.exists) {
          tx.delete(participantRef);
          const nextCount = Math.max(0, currentParticipants.size - 1);
          tx.set(classRef, {activeParticipantsCount: nextCount}, {merge: true});
        }

        if (attSnap.exists) {
          const attData = attSnap.data()!;
          const joinedAt = attData.joinedAt?.toDate
            ? attData.joinedAt.toDate()
            : now;
          const prevDuration = Number(attData.duration || 0);
          const sessionDuration = Math.max(
            0,
            Math.floor((now.getTime() - joinedAt.getTime()) / 1000),
          );
          tx.set(
            attendanceRef,
            {
              leftAt: admin.firestore.Timestamp.fromDate(now),
              duration: Math.max(prevDuration, sessionDuration),
            },
            {merge: true},
          );
        }
      });

      res.json({success: true});
    } catch (err) {
      res.status(500).json({error: `Failed to leave class: ${String(err)}`});
    }
  },
);

export const api = onRequest({cors: true}, app);
