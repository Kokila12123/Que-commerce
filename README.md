# TakeMyTrash - Municipal Waste Management Platform

This repository contains the complete codebase for both modules of the **TakeMyTrash** ecosystem:
1. **Citizen Portal** (User App)
2. **Driver / Collector App & Authority Dashboard** (Municipal Portals)

---

## 🚀 How to Run the Project from Scratch

When you pull or clone this repository, the external dependencies (like `node_modules/` or `.dart_tool/`) are intentionally excluded to keep the repository lightweight and to prevent build errors. Follow these steps to restore the packages and launch the applications on your machine:

### Prerequisites
Make sure you have the following installed on your machine:
*   [Flutter SDK](https://docs.flutter.dev/get-started/install) (v3.19.0 or later recommended)
*   [Node.js](https://nodejs.org/) (for Web/API dependencies if applicable)

---

### Step 1: Restore Dependencies (Package Re-creation)

Open your terminal and navigate to the project subfolders to restore packages:

1. **For the Driver & Authority App**:
   Navigate to the root folder of this repository and run:
   ```bash
   flutter pub get
   ```

2. **For the Citizen App**:
   Navigate to the `TakeMyTrash_user-main - Copy/mobile` folder and run:
   ```bash
   flutter pub get
   ```

*(This instantly recreates the `.dart_tool/` folders and downloads all standard Flutter packages listed in `pubspec.yaml` specifically for your computer's OS and path).*

---

### Step 2: Run the Web Servers

Once dependencies are restored, you can launch both apps on local development servers:

#### 1. Start the Citizen App (Port 8080)
Open a terminal in the `TakeMyTrash_user-main - Copy/mobile` folder and run:
```bash
flutter run -d web-server --web-port 8080 --web-hostname 127.0.0.1 --no-pub
```

#### 2. Start the Driver & Authority App (Port 8081)
Open a separate terminal in the root folder of this repository and run:
```bash
flutter run -d web-server --web-port 8081 --web-hostname 127.0.0.1 --no-pub
```

---

## 🌐 Local Access Links
Once both servers are running, access the portals in your web browser:
*   **Citizen / User Portal**: [http://127.0.0.1:8080](http://127.0.0.1:8080)
*   **Driver & Authority Dashboard**: [http://127.0.0.1:8081](http://127.0.0.1:8081)
