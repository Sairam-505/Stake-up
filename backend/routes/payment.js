const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const auth = require('../middleware/auth');
const Task = require('../models/Task');
const razorpay = require('../config/razorpay');

// POST /api/payment/create-order
// Called right before the user taps "Stake & Start"
router.post('/create-order', auth, async (req, res) => {
  try {
    const { taskId } = req.body;
    const task = await Task.findOne({ _id: taskId, userId: req.user._id });
    if (!task) return res.status(404).json({ success: false, message: 'Task not found' });
    if (task.status !== 'pending') return res.status(400).json({ success: false, message: 'Task already has an order' });

    const order = await razorpay.orders.create({
      amount: task.stakeAmount * 100, // paise
      currency: 'INR',
      receipt: `stakeup_${task._id}`,
      notes: { taskId: task._id.toString(), userId: req.user._id.toString() },
    });

    task.razorpayOrderId = order.id;
    await task.save();

    res.json({
      success: true,
      orderId: order.id,
      amount: order.amount,
      currency: order.currency,
      keyId: process.env.RAZORPAY_KEY_ID,
    });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// POST /api/payment/verify
// Called after Flutter Razorpay success callback
router.post('/verify', auth, async (req, res) => {
  try {
    const { razorpayOrderId, razorpayPaymentId, razorpaySignature, taskId } = req.body;

    // Verify signature
    const body = razorpayOrderId + '|' + razorpayPaymentId;
    const expectedSig = crypto.createHmac('sha256', process.env.RAZORPAY_KEY_SECRET).update(body).digest('hex');

    if (expectedSig !== razorpaySignature) {
      return res.status(400).json({ success: false, message: 'Invalid payment signature' });
    }

    const task = await Task.findOne({ _id: taskId, userId: req.user._id });
    if (!task) return res.status(404).json({ success: false, message: 'Task not found' });

    task.razorpayPaymentId = razorpayPaymentId;
    await task.save();

    res.json({ success: true, message: 'Payment verified' });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// POST /api/payment/refund
// Manual refund trigger (also called internally from tasks routes)
router.post('/refund', auth, async (req, res) => {
  try {
    const { taskId, partial } = req.body;
    const task = await Task.findOne({ _id: taskId, userId: req.user._id });
    if (!task || !task.razorpayPaymentId) {
      return res.status(400).json({ success: false, message: 'No payment found for this task' });
    }

    const refundAmount = partial ? Math.round(task.stakeAmount * 0.85) : task.stakeAmount;
    const refund = await razorpay.payments.refund(task.razorpayPaymentId, {
      amount: refundAmount * 100,
      speed: 'normal',
      notes: { reason: partial ? 'Task failed — 85% refund' : 'Task completed — full refund' },
    });

    task.razorpayRefundId = refund.id;
    task.refundAmount = refundAmount;
    await task.save();

    res.json({ success: true, refundId: refund.id, refundAmount });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// POST /api/payment/webhook (raw body)
router.post('/webhook', (req, res) => {
  try {
    const signature = req.headers['x-razorpay-signature'];
    const body = req.body; // raw Buffer
    const expectedSig = crypto.createHmac('sha256', process.env.RAZORPAY_WEBHOOK_SECRET).update(body).digest('hex');
    if (signature !== expectedSig) return res.status(400).json({ success: false });
    const event = JSON.parse(body.toString());
    console.log('Razorpay webhook event:', event.event);
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false });
  }
});

module.exports = router;
