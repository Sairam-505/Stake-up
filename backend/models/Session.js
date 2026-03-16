const mongoose = require('mongoose');

const sessionSchema = new mongoose.Schema({
  taskId:       { type: mongoose.Schema.Types.ObjectId, ref: 'Task', required: true },
  userId:       { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  lastHeartbeat:{ type: Date, default: Date.now },
  faceAbsenceSeconds: { type: Number, default: 0 },
  warnings:     { type: Number, default: 0 },
  status:       { type: String, enum: ['active', 'paused', 'ended'], default: 'active' },
}, { timestamps: true });

module.exports = mongoose.model('Session', sessionSchema);
