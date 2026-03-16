const express = require('express');
const router = express.Router();
const auth = require('../middleware/auth');
const Session = require('../models/Session');
const Task = require('../models/Task');

// In-memory partner matching queue
// Replace with Redis for production
const matchQueue = [];

// POST /api/sessions/:id/heartbeat
// Flutter sends this every 30 seconds with face detection result
router.post('/:id/heartbeat', auth, async (req, res) => {
  try {
    const { faceDetected } = req.body;
    const session = await Session.findOne({ _id: req.params.id, userId: req.user._id });
    if (!session || session.status !== 'active') {
      return res.status(404).json({ success: false, message: 'Session not found or ended' });
    }

    session.lastHeartbeat = new Date();
    if (!faceDetected) {
      session.faceAbsenceSeconds += 30;
    } else {
      session.faceAbsenceSeconds = 0;
    }

    let action = 'continue';
    if (session.faceAbsenceSeconds >= 60) {
      action = 'fail';
      session.status = 'ended';
    } else if (session.faceAbsenceSeconds >= 30) {
      action = 'warn';
      session.warnings += 1;
    }

    await session.save();
    res.json({ success: true, action, faceAbsenceSeconds: session.faceAbsenceSeconds });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// POST /api/sessions/partner/join-queue
// User requests an accountability partner
router.post('/partner/join-queue', auth, async (req, res) => {
  try {
    const { taskId, durationMinutes } = req.body;
    const userId = req.user._id.toString();

    // Remove existing entry for this user if any
    const existing = matchQueue.findIndex(e => e.userId === userId);
    if (existing !== -1) matchQueue.splice(existing, 1);

    // Try to find a match (same duration ±15 min, joined within last 5 minutes)
    const now = Date.now();
    const matchIdx = matchQueue.findIndex(e =>
      e.userId !== userId &&
      Math.abs(e.durationMinutes - durationMinutes) <= 15 &&
      (now - e.joinedAt) < 5 * 60 * 1000
    );

    if (matchIdx !== -1) {
      const match = matchQueue.splice(matchIdx, 1)[0];
      const partnerSessionRef = `partner_${Date.now()}`;
      return res.json({
        success: true,
        matched: true,
        partnerName: match.name,
        partnerSessionRef,
      });
    }

    // No match yet — add to queue
    matchQueue.push({ userId, taskId, durationMinutes, name: req.user.name, joinedAt: now });
    res.json({ success: true, matched: false, message: 'Added to matching queue' });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// DELETE /api/sessions/partner/leave-queue
router.delete('/partner/leave-queue', auth, async (req, res) => {
  const userId = req.user._id.toString();
  const idx = matchQueue.findIndex(e => e.userId === userId);
  if (idx !== -1) matchQueue.splice(idx, 1);
  res.json({ success: true });
});

module.exports = router;
