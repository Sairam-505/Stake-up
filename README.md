# StakeUp 🔥

A financial commitment-based productivity app for Indian college students.

## How It Works
1. Set a task with a time limit
2. Deposit ₹20–₹500 via Razorpay before starting
3. AI monitoring activates (webcam face detection)
4. ✅ Complete → full refund + reward points
5. ❌ Fail → 15% commission deducted, remainder to wallet

---

## Project Structure

```
stakeup/
├── backend/          # Node.js + Express + MongoDB
└── frontend/         # Flutter app
```

---

## Quick Start

### Backend
```bash
cd backend
npm install
cp .env.example .env   # fill in your keys
npm run dev
```

### Frontend
```bash
cd frontend
flutter pub get
flutter run
```

---

## Tech Stack
| Layer | Tech |
|-------|------|
| Frontend | Flutter |
| Backend | Node.js + Express |
| Database | MongoDB + Mongoose |
| Auth | Firebase Auth (OTP) |
| Payments | Razorpay |
| Realtime | Firebase Realtime DB |
| Face Detection | Google ML Kit |

---

## Build Order
1. Backend + Auth (prompts 6, 2)
2. Core UI — Task creation, Session, Home (prompts 3, 4, 10)
3. Payments (prompt 7)
4. Face detection, Wallet/Rewards, Accountability partner (prompts 5, 8, 9)
