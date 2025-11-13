# Firestore Security Rules Setup Guide

## How to Apply These Rules

### Option 1: Using Firebase Console (Recommended for Beginners)

1. **Go to Firebase Console**
   - Visit [https://console.firebase.google.com/](https://console.firebase.google.com/)
   - Select your project

2. **Navigate to Firestore Database**
   - Click on "Firestore Database" in the left sidebar
   - Click on the "Rules" tab at the top

3. **Copy and Paste Rules**
   - Open the `firestore.rules` file from this project
   - Copy all the content
   - Paste it into the Firebase Console rules editor
   - Click "Publish" to save

### Option 2: Using Firebase CLI

1. **Install Firebase CLI** (if not already installed)
   ```bash
   npm install -g firebase-tools
   ```

2. **Login to Firebase**
   ```bash
   firebase login
   ```

3. **Initialize Firebase in your project** (if not already done)
   ```bash
   firebase init firestore
   ```

4. **Deploy Rules**
   ```bash
   firebase deploy --only firestore:rules
   ```

## Rules Overview

The security rules provide:

### ✅ **Users Collection**
- Users can read their own data
- Users can create their own document during signup
- Users can update their own basic info (but not role)
- Only admins can change roles or delete users

### ✅ **Machine Collection**
- All authenticated users can read machines
- Only admins can create, update, or delete machines

### ✅ **Assigned Machines Collection**
- Admins can read all assignments
- Technicians can read their own assignments
- Only admins can create, update, or delete assignments

### ✅ **Maintenance Logs Collection**
- Admins can read all logs
- Technicians can read their own logs
- Technicians can create logs (for their assigned machines)
- Only admins can update or delete logs

### ✅ **Spare Parts Collection**
- All authenticated users can read spare parts
- Spare parts can be created when maintenance logs are added
- Only admins can update or delete spare parts

### ✅ **Spare Part Requests Collection**
- Admins can read all requests
- Technicians can read their own requests
- Technicians can create requests
- Only admins can update request status or delete requests

## Testing the Rules

After applying the rules, test your app:

1. **Login as Technician**
   - Should be able to view assigned machines
   - Should be able to create maintenance logs
   - Should be able to create spare part requests
   - Should NOT be able to delete machines or change user roles

2. **Login as Admin**
   - Should be able to view all data
   - Should be able to create, update, and delete machines
   - Should be able to manage all requests
   - Should be able to change user roles

## Troubleshooting

### Error: "Missing or insufficient permissions"

**Possible causes:**
1. Rules not published yet - Make sure you clicked "Publish" in Firebase Console
2. User role not set correctly - Check that user document has `role` field set to 'admin' or 'technician'
3. User document doesn't exist - Make sure user document was created during signup

### Error: "The caller does not have permission to execute the specified operation"

**Solution:**
1. Check that the user is authenticated (`request.auth != null`)
2. Verify the user's role in Firestore: Go to `users/{userId}` and check the `role` field
3. Make sure the rules are published (wait a few seconds after publishing)

### Testing User Role

To check a user's role in Firestore:
1. Go to Firebase Console → Firestore Database
2. Navigate to `users` collection
3. Find the user's document (document ID = their Firebase Auth UID)
4. Check the `role` field - it should be either 'admin' or 'technician'

## Important Notes

⚠️ **Security Warning**: These rules allow authenticated users to read machines and spare parts. If you want stricter security:
- You can modify the rules to only allow technicians to read machines assigned to them
- You can add additional validation for data structure

⚠️ **Development vs Production**: 
- For development, you might want more permissive rules
- For production, consider adding more strict validations

## Quick Fix for Development (Temporary)

If you need to test quickly and don't want to set up roles yet, you can use this temporary rule (⚠️ **NOT FOR PRODUCTION**):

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

**Remember to replace this with the proper rules before deploying to production!**

