# Quick Fix: Firestore Rules for Permission Error

## ⚡ Quick Solution (Copy & Paste)

If you're getting permission errors, here's a simplified set of rules that will work immediately:

### Step 1: Go to Firebase Console
1. Visit [https://console.firebase.google.com/](https://console.firebase.google.com/)
2. Select your project
3. Go to **Firestore Database** → **Rules** tab

### Step 2: Replace with These Rules

**Copy this entire block and paste it into Firebase Console:**

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Helper: Check if authenticated
    function isAuth() {
      return request.auth != null;
    }
    
    // Helper: Check if user is admin
    function isAdmin() {
      return isAuth() && 
             exists(/databases/$(database)/documents/users/$(request.auth.uid)) &&
             get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    // Helper: Check if user owns document
    function isOwner(userId) {
      return isAuth() && request.auth.uid == userId;
    }

    // ========== USERS ==========
    match /users/{userId} {
      allow read: if isAuth() && request.auth.uid == userId;
      allow create: if isAuth() && request.auth.uid == userId;
      allow update: if isAuth() && (request.auth.uid == userId || isAdmin());
      allow delete: if isAdmin();
    }

    // ========== MACHINE ==========
    match /machine/{machineId} {
      allow read: if isAuth();
      allow write: if isAdmin();
    }

    // ========== ASSIGNED_MACHINES ==========
    match /assigned_machines/{assignmentId} {
      allow read: if isAuth();
      allow write: if isAdmin();
    }

    // ========== MAINTENANCE_LOGS ==========
    match /maintenance_logs/{logId} {
      allow read: if isAuth();
      allow create: if isAuth() && request.resource.data.technicianId == request.auth.uid;
      allow update, delete: if isAdmin();
    }

    // ========== SPARE_PARTS ==========
    match /spare_parts/{partId} {
      allow read, create: if isAuth();
      allow update, delete: if isAdmin();
    }

    // ========== SPARE_PART_REQUESTS ==========
    match /spare_part_requests/{requestId} {
      allow read: if isAuth();
      allow create: if isAuth() && request.resource.data.technicianId == request.auth.uid;
      allow update, delete: if isAdmin();
    }
  }
}
```

### Step 3: Click "Publish"

After pasting, click the **"Publish"** button to save the rules.

## 🔍 Troubleshooting

### Still Getting Permission Errors?

1. **Check User Role**: 
   - Go to Firestore → `users` collection
   - Find your user document (document ID = your Firebase Auth UID)
   - Make sure it has a `role` field set to either `'admin'` or `'technician'`

2. **Check Authentication**:
   - Make sure you're logged in
   - Check Firebase Auth in the console to verify your user exists

3. **Wait a Few Seconds**:
   - Rules can take 10-30 seconds to propagate after publishing

### Temporary Development Rules (⚠️ NOT FOR PRODUCTION)

If you need to test immediately and don't care about security:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

**⚠️ WARNING**: This allows any authenticated user to read/write everything. Only use for development!

## 📝 What Each Rule Does

- **users**: Users can manage their own profile, admins can manage all
- **machine**: Everyone can read, only admins can modify
- **assigned_machines**: Everyone can read, only admins can modify
- **maintenance_logs**: Everyone can read, users can create their own logs
- **spare_parts**: Everyone can read/create, only admins can modify/delete
- **spare_part_requests**: Everyone can read, users can create their own requests, only admins can modify/delete

