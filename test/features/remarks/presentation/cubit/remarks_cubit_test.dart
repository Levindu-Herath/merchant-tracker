import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/remarks/domain/remark.dart';
import 'package:merchant_tracker/features/remarks/domain/remark_repository.dart';
import 'package:merchant_tracker/features/remarks/presentation/cubit/remarks_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../remark_fixtures.dart';

class _MockRemarkRepository extends Mock implements RemarkRepository {}

typedef _Remarks = Result<List<Remark>>;

const _id = testRemarkOrderId;

void main() {
  late _MockRemarkRepository repo;
  late StreamController<_Remarks> remarks;

  final first = testRemark('r1', day: 8);
  final second = testRemark('r2', day: 4, readBy: 2);

  setUpAll(() => registerFallbackValue(testAuthor));

  setUp(() {
    repo = _MockRemarkRepository();
    // Broadcast: retry listens again, as Firestore allows.
    remarks = StreamController<_Remarks>.broadcast();
    when(() => repo.watchRemarks(_id)).thenAnswer((_) => remarks.stream);
  });

  tearDown(() => remarks.close());

  RemarksCubit build() => RemarksCubit(repo);

  void stubAdd(Result<RemarkWrite> result) => when(
    () => repo.addRemark(
      any(),
      text: any(named: 'text'),
      tags: any(named: 'tags'),
      author: any(named: 'author'),
    ),
  ).thenAnswer((_) async => result);

  /// Watches and delivers an empty list, so adds start from Empty.
  Future<void> ready(RemarksCubit cubit) async {
    await cubit.watch(_id, author: testAuthor);
    remarks.add(const Ok([]));
    await Future<void>.delayed(Duration.zero);
  }

  group('list', () {
    blocTest<RemarksCubit, RemarksState>(
      'loaded, then a new remark appears live',
      build: build,
      act: (cubit) async {
        await cubit.watch(_id, author: testAuthor);
        remarks.add(Ok([first]));
        await Future<void>.delayed(Duration.zero);
        remarks.add(Ok([testRemark('r3', pending: true), first]));
      },
      expect: () => [
        const RemarksLoading(),
        RemarksLoaded([first]),
        RemarksLoaded([testRemark('r3', pending: true), first]),
      ],
    );

    blocTest<RemarksCubit, RemarksState>(
      'no remarks is empty',
      build: build,
      act: (cubit) async {
        await cubit.watch(_id, author: testAuthor);
        remarks.add(const Ok([]));
      },
      expect: () => const [RemarksLoading(), RemarksEmpty()],
    );

    blocTest<RemarksCubit, RemarksState>(
      'a stream error is a failure; retry listens again',
      build: build,
      act: (cubit) async {
        await cubit.watch(_id, author: testAuthor);
        remarks.add(const Err(ForbiddenFailure()));
        await Future<void>.delayed(Duration.zero);
        await cubit.retry();
        remarks.add(Ok([first, second]));
      },
      expect: () => [
        const RemarksLoading(),
        const RemarksFailure(ForbiddenFailure()),
        const RemarksLoading(),
        RemarksLoaded([first, second]),
      ],
      verify: (_) => verify(() => repo.watchRemarks(_id)).called(2),
    );
  });

  group('add remark', () {
    blocTest<RemarksCubit, RemarksState>(
      'success: saving, then saved, with the text as typed, tags in fixed '
      'order and the signed-in author',
      setUp: () => stubAdd(const Ok(RemarkWrite.saved)),
      build: build,
      act: (cubit) async {
        await ready(cubit);
        await cubit.addRemark(
          'Call before 5 pm',
          tags: {RemarkTag.callFirst, RemarkTag.fragile},
        );
      },
      skip: 2,
      expect: () => const [
        RemarksEmpty(submission: RemarkSaving()),
        RemarksEmpty(submission: RemarkSaved(RemarkWrite.saved)),
      ],
      verify: (_) => verify(
        () => repo.addRemark(
          _id,
          text: 'Call before 5 pm',
          tags: [RemarkTag.fragile, RemarkTag.callFirst],
          author: testAuthor,
        ),
      ).called(1),
    );

    blocTest<RemarksCubit, RemarksState>(
      'offline: saved but queued',
      setUp: () => stubAdd(const Ok(RemarkWrite.queued)),
      build: build,
      act: (cubit) async {
        await ready(cubit);
        await cubit.addRemark('Fragile, handle with care');
      },
      skip: 3,
      expect: () => const [
        RemarksEmpty(submission: RemarkSaved(RemarkWrite.queued)),
      ],
    );

    blocTest<RemarksCubit, RemarksState>(
      'validation: blank text and over 500 characters send nothing',
      build: build,
      act: (cubit) async {
        await ready(cubit);
        await cubit.addRemark('   ');
        await cubit.addRemark('x' * 501);
      },
      skip: 2,
      expect: () => const [
        RemarksEmpty(submission: RemarkInvalid('Write a remark first.')),
        RemarksEmpty(
          submission: RemarkInvalid('Keep it to 500 characters or fewer.'),
        ),
      ],
      verify: (_) => verifyNever(
        () => repo.addRemark(
          any(),
          text: any(named: 'text'),
          tags: any(named: 'tags'),
          author: any(named: 'author'),
        ),
      ),
    );

    blocTest<RemarksCubit, RemarksState>(
      'exactly 500 characters is allowed',
      setUp: () => stubAdd(const Ok(RemarkWrite.saved)),
      build: build,
      act: (cubit) async {
        await ready(cubit);
        await cubit.addRemark('x' * 500);
      },
      verify: (cubit) =>
          expect(cubit.state.submission, const RemarkSaved(RemarkWrite.saved)),
    );

    blocTest<RemarksCubit, RemarksState>(
      'permission denied is the Forbidden failure, and the list is kept',
      setUp: () => stubAdd(const Err(ForbiddenFailure())),
      build: build,
      act: (cubit) async {
        await cubit.watch(_id, author: testAuthor);
        remarks.add(Ok([first]));
        await Future<void>.delayed(Duration.zero);
        await cubit.addRemark('Stock sold out');
      },
      skip: 2,
      expect: () => [
        RemarksLoaded([first], submission: const RemarkSaving()),
        RemarksLoaded([
          first,
        ], submission: const RemarkSaveFailed(ForbiddenFailure())),
      ],
    );

    blocTest<RemarksCubit, RemarksState>(
      'a second Save while saving is ignored',
      setUp: () =>
          when(
            () => repo.addRemark(
              any(),
              text: any(named: 'text'),
              tags: any(named: 'tags'),
              author: any(named: 'author'),
            ),
          ).thenAnswer((_) async {
            await Future<void>.delayed(const Duration(milliseconds: 10));
            return const Ok(RemarkWrite.saved);
          }),
      build: build,
      act: (cubit) async {
        await ready(cubit);
        await Future.wait([cubit.addRemark('One'), cubit.addRemark('One')]);
      },
      verify: (_) => verify(
        () => repo.addRemark(
          any(),
          text: any(named: 'text'),
          tags: any(named: 'tags'),
          author: any(named: 'author'),
        ),
      ).called(1),
    );

    blocTest<RemarksCubit, RemarksState>(
      'without a signed-in author nothing is sent',
      build: build,
      act: (cubit) async {
        await cubit.watch(_id);
        await cubit.addRemark('Hello');
      },
      expect: () => const [
        RemarksLoading(),
        RemarksLoading(submission: RemarkSaveFailed(SessionExpiredFailure())),
      ],
    );

    blocTest<RemarksCubit, RemarksState>(
      'resetSubmission clears a validation message',
      build: build,
      act: (cubit) async {
        await ready(cubit);
        await cubit.addRemark('');
        cubit.resetSubmission();
      },
      skip: 3,
      expect: () => const [RemarksEmpty()],
    );
  });
}
