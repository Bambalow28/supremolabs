// Hushlist's Firebase project, started as the named app 'hushlist' (see
// lib/app/backends.dart). It lives in `supremolabs` for now and is meant to
// move: everything project-specific is in the block below and in the
// `hushlist` alias in .firebaserc. Steps: docs/hushlist-move.md.
// Web client keys are public identifiers, not secrets; access is enforced by
// firestore.rules.
import 'package:firebase_core/firebase_core.dart';

const _projectId = 'supremolabs';
const _appId = '1:517188359379:web:a80078cd8d8d48e1eb3026';
const _apiKey = 'AIzaSyBaILik4TDcPKbp43otUrBNfY3tD_Pb_HI';
const _senderId = '517188359379';
const _region = 'us-central1';

const hushlistFirebaseOptions = FirebaseOptions(
  apiKey: _apiKey,
  appId: _appId,
  messagingSenderId: _senderId,
  projectId: _projectId,
  authDomain: '$_projectId.firebaseapp.com',
  storageBucket: '$_projectId.firebasestorage.app',
);

bool get hushlistConfigured => hushlistFirebaseOptions.apiKey.isNotEmpty;

/// Cloud Function that reads a product page (functions/index.js `readLink`).
const hushlistReadLinkUrl =
    'https://$_region-$_projectId.cloudfunctions.net/readLink';

/// Cloud Function that stores an invitation and emails it (functions/index.js `sendInvite`).
const hushlistSendInviteUrl =
    'https://$_region-$_projectId.cloudfunctions.net/sendInvite';
