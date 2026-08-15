# TakeMyTrash — Standalone User Frontend App

A high-performance, modern Flutter application for users to book trash pickup services, with real-time collector tracking simulation, payment processing UI, and complete offline/standalone operation.

> **Note**: Database and backend server dependencies have been disconnected. The application runs autonomously in **Standalone Mode** using local state and simulated real-time events. No PostgreSQL, SQLite, Redis, or Node.js server is required to run the app.

---

## 📁 Project Structure

```
TakeMyTrash_user/
├── mobile/           # Standalone Flutter Mobile & Web App
└── website/          # Modern React Landing Page
```

---

## 🚀 Quick Start (Standalone Frontend App)

### Prerequisites
- Flutter SDK (3.20+) installed and on PATH

### Running the Mobile / Web App

```bash
cd mobile

# Get dependencies
flutter pub get

# Run on Chrome Web Browser
flutter run -d chrome

# Or run on connected Android / iOS / Desktop device
flutter run
```

---

## 🛠️ Standalone App Features

- **Instant Authentication**: Auto-logs in with demo account (`alex.johnson@example.com`) or accepts any email/password input.
- **Booking Creation**: Book immediate or scheduled trash pickups with custom waste types, addresses, and quantities.
- **Simulated Collector Matching**: Animated searching screen that assigns a nearby collector ("Rajesh Kumar", 4.9⭐) within 2-3 seconds.
- **Mock Payment Processing**: Seamless checkout UI with instant payment confirmation.
- **Interactive Map Tracking**: Live collector location simulation moving towards user address on OpenStreetMap (`flutter_map`).
- **Rating & Reviews**: Submit star ratings and feedback stored directly in local app state.
- **Booking History & Stats**: Filter and review past/active pickups.

---

## 📱 Application Screens

1. **Splash Screen** — Session load & auto-login check
2. **Login / Register** — Demo authentication flow
3. **Dashboard** — Green stats, carbon offset counter, active bookings, quick actions
4. **Book Pickup** — Immediate vs. Scheduled choice
5. **Address Selector** — Interactive address entry
6. **Booking Details** — Waste category (Plastic, E-Waste, Organic, Metal), quantity, notes
7. **Booking Review** — Summary and estimated price calculation
8. **Collector Assignment** — Animated radar matching
9. **Payment Checkout** — Secure fee calculation & confirmation
10. **Live Map Tracking** — Moving collector icon with real-time ETA updates
11. **Rating & Feedback** — Star rating & review tag selector
12. **History & Profile** — Past bookings list & user settings

---

## 🛠️ Tech Stack

| Layer | Technology |
|-------|-----------|
| Mobile / Web | Flutter 3 (Dart) |
| Architecture | Provider State Management |
| Routing | `go_router` |
| Maps | `flutter_map` + `latlong2` |
| Storage | `flutter_secure_storage` + Local Mock Data Service |
| UI Design | Dark Theme, Glassmorphism, Google Fonts (`Outfit` / `Inter`) |
