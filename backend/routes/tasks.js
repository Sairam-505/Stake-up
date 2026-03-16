const express = require('express');
const router = express.Router();
const auth = require('../middleware/auth');
const Task = require('../models/Task');
const User = require('../models/User');
const Wallet = require('../models/Wallet');
const Session = require('../models/Session');
const razorpay = require('../config/razorpay');

const COMMISSION_RATE = 0.15;

// Reward points formula
function calcPoints(stakeAmount) {
  if (stakeAmount >= 500) return stakeAmount + 100; // Bonus
  return stakeAmount;
}

// POST /api/tasks/create
router.post('/create', auth, async (req, res) => {
  try {
    const { name, durationMinutes, stakeAmount, verificationMethod } = req.body;
    if (!name || !durationMinutes || !stakeAmount) {
      return res.status(400).json({ success: false, message: 'name, durationMinutes and stakeAmount are required' });
    }
    if (stakeAmount < 20 || stakeAmount > 500) {
      return res.status(400).json({ success: false, message: 'Stake must be between ₹20 and ₹500' });
    }
    const task = await Task.create({ userId: req.user._id, name, durationMinutes, stakeAmount, verificationMethod: verificationMethod || 'webcam' });
    res.status(201).json({ success: true, task });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// POST /api/tasks/:id/start
router.post('/:id/start', auth, async (req, res) => {
  try {
    const task = await Task.findOne({ _id: req.params.id, userId: req.user._id });
    if (!task) return res.status(404).json({ success: false, message: 'Task not found' });
    if (task.status !== 'pending') return res.status(400).json({ success: false, message: 'Task already started' });

    task.status = 'active';
    task.startedAt = new Date();
    await task.save();

    const session = await Session.create({ taskId: task._id, userId: req.user._id });
    res.json({ success: true, task, sessionId: session._id });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// POST /api/tasks/:id/complete
router.post('/:id/complete', auth, async (req, res) => {
  try {
    const task = await Task.findOne({ _id: req.params.id, userId: req.user._id });
    if (!task) return res.status(404).json({ success: false, message: 'Task not found' });
    if (task.status !== 'active') return res.status(400).json({ success: false, message: 'Task not active' });

    // Initiate Razorpay full refund
    let refundId = null;
    if (task.razorpayPaymentId) {
      try {
        const refund = await razorpay.payments.refund(task.razorpayPaymentId, { amount: task.stakeAmount * 100, speed: 'normal', notes: { reason: 'Task completed' } });
        refundId = refund.id;
      } catch (refundErr) {
        console.error('Razorpay refund error:', refundErr.message);
        // Credit to wallet as fallback
        const wallet = await Wallet.findOne({ userId: req.user._id });
        wallet.balance += task.stakeAmount;
        wallet.transactions.push({ type: 'refund', amount: task.stakeAmount, description: 'Task completed — wallet credit (refund failed)', taskId: task._id });
        await wallet.save();
      }
    }

    task.status = 'completed';
    task.completedAt = new Date();
    task.razorpayRefundId = refundId;
    task.refundAmount = task.stakeAmount;
    await task.save();

    // Award reward points
    const points = calcPoints(task.stakeAmount);
    await User.findByIdAndUpdate(req.user._id, { $inc: { rewardPoints: points } });

    // Update streak
    const user = await User.findById(req.user._id);
    const today = new Date().toDateString();
    const lastActive = user.lastActiveDate ? new Date(user.lastActiveDate).toDateString() : null;
    if (lastActive !== today) {
      const yesterday = new Date(Date.now() - 86400000).toDateString();
      user.streak = lastActive === yesterday ? user.streak + 1 : 1;
      user.lastActiveDate = new Date();
      await user.save();
    }

    await Session.findOneAndUpdate({ taskId: task._id }, { status: 'ended' });

    res.json({ success: true, task, pointsEarned: points, refundId });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// POST /api/tasks/:id/fail
router.post('/:id/fail', auth, async (req, res) => {
  try {
    const task = await Task.findOne({ _id: req.params.id, userId: req.user._id });
    if (!task) return res.status(404).json({ success: false, message: 'Task not found' });
    if (task.status !== 'active') return res.status(400).json({ success: false, message: 'Task not active' });

    const commission = Math.round(task.stakeAmount * COMMISSION_RATE);
    const refundAmount = task.stakeAmount - commission;

    task.status = 'failed';
    task.commissionAmount = commission;
    task.refundAmount = refundAmount;
    await task.save();

    // Partial refund via Razorpay
    if (task.razorpayPaymentId) {
      try {
        await razorpay.payments.refund(task.razorpayPaymentId, { amount: refundAmount * 100, speed: 'normal', notes: { reason: 'Task failed — partial refund' } });
      } catch (refundErr) {
        // Fallback: credit wallet
        const wallet = await Wallet.findOne({ userId: req.user._id });
        wallet.balance += refundAmount;
        wallet.transactions.push({ type: 'refund', amount: refundAmount, description: 'Task failed — wallet credit', taskId: task._id });
        wallet.transactions.push({ type: 'commission', amount: commission, description: 'StakeUp service commission (15%)', taskId: task._id });
        await wallet.save();
      }
    }

    await Session.findOneAndUpdate({ taskId: task._id }, { status: 'ended' });
    res.json({ success: true, task, commission, refundAmount });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// GET /api/tasks
router.get('/', auth, async (req, res) => {
  try {
    const tasks = await Task.find({ userId: req.user._id }).sort({ createdAt: -1 }).limit(20);
    res.json({ success: true, tasks });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

module.exports = router;
