const mongoose = require('mongoose');

const userSchema = new mongoose.Schema({
  firebaseUid:  { type: String, required: true, unique: true },
  name:         { type: String, required: true },
  phone:        { type: String, required: true, unique: true },
  college:      { type: String, default: '' },
  upiId:        { type: String, default: '' },
  rewardPoints: { type: Number, default: 0 },
  tier:         { type: String, enum: ['bronze', 'silver', 'gold'], default: 'bronze' },
  streak:       { type: Number, default: 0 },
  lastActiveDate: { type: Date },
}, { timestamps: true });

// Auto-update tier based on points
userSchema.pre('save', function (next) {
  if (this.rewardPoints >= 2000) this.tier = 'gold';
  else if (this.rewardPoints >= 500) this.tier = 'silver';
  else this.tier = 'bronze';
  next();
});

module.exports = mongoose.model('User', userSchema);
