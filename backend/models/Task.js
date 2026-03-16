const mongoose = require('mongoose');

const taskSchema = new mongoose.Schema({
  userId:           { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  name:             { type: String, required: true },
  durationMinutes:  { type: Number, required: true },
  stakeAmount:      { type: Number, required: true },
  verificationMethod: { type: String, enum: ['webcam', 'screen', 'partner'], default: 'webcam' },
  status:           { type: String, enum: ['pending', 'active', 'completed', 'failed', 'abandoned'], default: 'pending' },

  // Payment
  razorpayOrderId:  { type: String },
  razorpayPaymentId:{ type: String },
  razorpayRefundId: { type: String },

  // Timing
  startedAt:        { type: Date },
  completedAt:      { type: Date },

  // Accountability partner
  partnerId:        { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
  partnerSessionId: { type: String },

  // Commission
  commissionAmount: { type: Number, default: 0 },
  refundAmount:     { type: Number, default: 0 },
}, { timestamps: true });

module.exports = mongoose.model('Task', taskSchema);
