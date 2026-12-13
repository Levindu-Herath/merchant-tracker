import 'package:firebase_core/firebase_core.dart';

import 'failures.dart';

/// Maps a Firestore error to a [Failure]; anything else goes through
/// [Failure.fromException].
///
/// `permission-denied` usually means the query or document is not this
/// merchant's, which the rules refuse.
Failure firestoreFailure(Object error) => switch (error) {
  FirebaseException(:final code) => switch (code) {
    'unavailable' => const NoConnectionFailure(),
    'deadline-exceeded' => const TimeoutFailure(),
    'permission-denied' => const ForbiddenFailure(),
    'unauthenticated' => const SessionExpiredFailure(),
    'not-found' => const NotFoundFailure(),
    _ => const UnexpectedFailure(),
  },
  _ => Failure.fromException(error),
};
