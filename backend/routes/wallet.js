const express = require('express');
const router = express.Router();
const auth = require('../middleware/auth');
const Wallet = require('../models/Wallet');
const User = require('../models/User');

// GET /api/wallet/balance
router.get('/balance', auth, async (req, res) => {
  try {
    const wallet = await Wallet.findOne({ userId: req.user._id });
    const user = await User.findById(req.user._id).select('rewardPoints tier streak');
    res.json({ success: true, balance: wallet?.balance || 0, rewardPoints: user.rewardPoints, tier: user.tier, streak: user.streak });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// GET /api/wallet/transactions
router.get('/transactions', auth, async (req, res) => {
  try {
    const wallet = await Wallet.findOne({ userId: req.user._id }).populate('transactions.taskId', 'name');
    const txs = wallet ? [...wallet.transactions].reverse().slice(0, 50) : [];
    res.json({ success: true, transactions: txs });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

// POST /api/wallet/withdraw
// Initiate UPI withdrawal — integrate with your payment gateway's payout API here
router.post('/withdraw', auth, async (req, res) => {
  try {
    const { amount } = req.body;
    if (!amount || amount < 50) {
      return res.status(400).json({ success: false, message: 'Minimum withdrawal is ₹50' });
    }
    const wallet = await Wallet.findOne({ userId: req.user._id });
    if (!wallet || wallet.balance < amount) {
      return res.status(400).json({ success: false, message: 'Insufficient wallet balance' });
    }
    const user = await User.findById(req.user._id);
    if (!user.upiId) {
      return res.status(400).json({ success: false, message: 'Please add a UPI ID in your profile first' });
    }

    wallet.balance -= amount;
    wallet.transactions.push({ type: 'withdrawal', amount, description: `Withdrawal to UPI: ${user.upiId}` });
    await wallet.save();

    // TODO: trigger actual Razorpay/Cashfree payout to user.upiId

    res.json({ success: true, message: 'Withdrawal initiated — will reflect in 24h', newBalance: wallet.balance });
  } catch (err) {
    res.status(500).json({ success: false, message: err.message });
  }
});

module.exports = router;
