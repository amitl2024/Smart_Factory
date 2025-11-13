# Firestore Security Rules - Complete Guide

## 🚀 Quick Setup (3 Steps)

### 1. Open Firebase Console
- Go to: https://console.firebase.google.com/
- Select your project
- Click **Firestore Database** → **Rules** tab

### 2. Copy Rules from `firestore.rules.simple`
Open the file `firestore.rules.simple` in this project and copy ALL the content.

### 3. Paste and Publish
- Paste into Firebase Console rules editor
- Click **"Publish"** button
- Wait 10-30 seconds for rules to propagate

## 📋 Collections and Permissions

### ✅ `users` Collection
- **Read**: Users can read their own data
- **Create**: Users can create their own document (during signup)
- **Update**: Users can update their own data (but not role), Admins can update anyone
- **Delete**: Only admins

### ✅ `machine` Collection  
- **Read**: All authenticated users
- **Write** (create/update/delete): Only admins

### ✅ `assigned_machines` Collection
- **Read**: All authenticated users
- **Write**: Only admins

### ✅ `maintenance_logs` Collection
- **Read**: All authenticated users (app filters by technicianId)
- **Create**: Authenticated users (must set technicianId to their own UID)
- **Update/Delete**: Only admins

### ✅ `spare_parts` Collection
- **Read/Create**: All authenticated users
- **Update/Delete**: Only admins

### ✅ `spare_part_requests` Collection
- **Read**: All authenticated users (app filters by technicianId for technicians)
- **Create**: Authenticated users (must set technicianId to their own UID)
- **Update/Delete**: Only admins

## 🔧 Common Issues & Solutions

### Issue 1: "Permission denied" on signup
**Solution**: Make sure the user document is created with the correct structure:
```javascript
{
  name: "User Name",
  email: "user@example.com",
  role: "technician", // or "admin"
  // ... other fields
}
```

### Issue 2: "Permission denied" when reading machines
**Solution**: 
1. Check if user is authenticated (logged in)
2. Verify user document exists in `users` collection
3. Make sure rules are published

### Issue 3: Admin can't do admin operations
**Solution**: 
1. Check user document in Firestore: `users/{userId}`
2. Verify `role` field is set to `'admin'` (exactly, case-sensitive)
3. Make sure you're logged in as that user

### Issue 4: Technician can't create maintenance logs
**Solution**:
1. Make sure `technicianId` in the log matches `request.auth.uid`
2. Verify user is authenticated
3. Check that user document exists

## 🧪 Testing Checklist

After applying rules, test:

- [ ] Sign up as new user → Should create user document
- [ ] Login as technician → Should see assigned machines
- [ ] Create maintenance log → Should work
- [ ] Create spare part request → Should work
- [ ] Login as admin → Should see all machines
- [ ] Admin creates machine → Should work
- [ ] Admin approves request → Should work
- [ ] Technician tries to delete machine → Should fail (permission denied)

## 📝 Important Notes

1. **User Role**: The `role` field in user documents must be exactly `'admin'` or `'technician'` (lowercase, in quotes)

2. **Indexes**: Some queries may require composite indexes. Firebase will prompt you to create them automatically when needed.

3. **Rules Propagation**: Rules can take 10-30 seconds to take effect after publishing.

4. **Development vs Production**: 
   - The rules in `firestore.rules.simple` are production-ready
   - For development, you can use the temporary rules in `QUICK_FIX_RULES.md` (but replace before production!)

## 🔒 Security Best Practices

✅ **DO**:
- Keep rules restrictive (only allow what's needed)
- Always validate user authentication
- Check user roles for admin operations
- Validate data structure in create/update rules

❌ **DON'T**:
- Use overly permissive rules in production
- Allow unauthenticated access
- Allow users to change their own role
- Skip validation of required fields

## 📞 Need Help?

If you're still getting permission errors:

1. **Check Firebase Console → Firestore → Rules** - Make sure rules are published
2. **Check User Document** - Verify `role` field exists and is correct
3. **Check Authentication** - Make sure user is logged in
4. **Check Console Logs** - Look for specific error messages
5. **Wait 30 seconds** - Rules need time to propagate

## 🎯 Rule Files in This Project

- `firestore.rules` - Full rules with detailed comments
- `firestore.rules.simple` - Simplified version (recommended for quick setup)
- `QUICK_FIX_RULES.md` - Quick reference guide
- `FIRESTORE_RULES_SETUP.md` - Detailed setup instructions

