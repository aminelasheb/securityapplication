# SecurityApplication

A Flutter application with a FastAPI backend for security-related functionality (e.g., provisioning codes, managing accounts, etc.).

## Folder Structure

```
lib/
├── backend/      # Python backend server (FastAPI)
│   └── app/
├── models/       # Dart models
├── services/     # Dart service classes (API calls, etc.)
├── state/        # State management (e.g., Provider, Riverpod)
└── utils/        # Utility functions
```

## Prerequisites

* [Flutter](https://flutter.dev/docs/get-started/install)
* [Python 3.x](https://www.python.org/downloads/)
* pip (Python package manager)

## Backend Setup (FastAPI)

1. Navigate to the backend folder:

```bash
cd lib\backend\app
```

2. (Optional) Create a virtual environment:

```bash
python -m venv venv
.\venv\Scripts\activate
```

3. Install dependencies:

```bash
pip install -r requirements.txt
```

4. Run the FastAPI server:

```bash
uvicorn main:app --reload
```

The server will start at `http://localhost:8000`.

> ⚠️ Make sure the backend server is running before starting the Flutter app. The app depends on it for API calls.

## Flutter App Setup

1. Navigate to the project root:

```bash
cd C:\Users\malas\StudioProjects\securityapplication
```

2. Get dependencies:

```bash
flutter pub get
```

3. Run the Flutter app on an emulator or device:

```bash
flutter run
```

## Usage

* Use the Flutter app to interact with the FastAPI backend (provision codes, manage accounts, etc.).
* Make sure the backend URL in your services matches the running server URL (`http://localhost:8000`).

---
