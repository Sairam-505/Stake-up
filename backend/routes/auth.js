const express = require('express');
const router = express.Router();
const admin = require('../config/firebase');
const User = require('../models/User');
const Wallet = require('../models/Wallet');
const authMiddleware = require('../middleware/auth');

// POST /api/auth/send-otp
// Firebase handles OTP sending on the client — this endpoint is a no-op stub
// kept for documentation / future SMS fallback
router.post('/send-otp', async (req, res) => {
  const { phone } = req.body;
  if (!phone) return res.status(400).json({ success: false, message: 'Phone required' });
  res.json({ success: true, message: 'OTP sent via Firebase' });
});

// POST /api/auth/verify-otp
// Client verifies OTP with Firebase, gets an ID token, then calls this endpoint
// to create/fetch the user in our MongoDB
router.post('/verify-otp', async (req, res) => {
  try {
    const { idToken, name, college, upiId } = req.body;
    if (!idToken) return res.status(400).json({ success: false, message: 'idToken required' });

    const decoded = await admin.auth().verifyIdToken(idToken);
    const { uid, phone_number } = decoded;

    let user = await User.findOne({ firebaseUid: uid });
    if (!user) {
      user = await User.create({ firebaseUid: uid, phone: phone_number, name: name || 'User', college, upiId });
      await Wallet.create({ userId: user._id });
    } else if (name) {
      user.name = name;
      user.college = college || user.college;
      user.upiId = upiId || user.upiId;
      await user.save();
    }

    res.json({ success: true, user: { id: user._id, name: user.name, phone: user.phone, college: user.college, tier: user.tier, rewardPoints: user.rewardPoints, streak: user.streak } });
  } catch (err) {
    res.status(401).json({ success: false, message: err.message });
  }
});

// GET /api/auth/me
router.get('/me', authMiddleware, (req, res) => {
  const u = req.user;
  res.json({ success: true, user: { id: u._id, name: u.name, phone: u.phone, college: u.college, tier: u.tier, rewardPoints: u.rewardPoints, streak: u.streak } });
});

// PUT /api/auth/profile
router.put('/profile', authMiddleware, async (req, res) => {
  try {
    const { name, college, upiId } = req.body;
    const user = req.user;
    if (name) user.name = name;
    if (college) user.college = college;
    if (upiId) user.upiId = upiId;
    await user.save();
    res.json({ success: true, user });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

module.exports = router;
