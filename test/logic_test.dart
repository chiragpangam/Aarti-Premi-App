import 'package:flutter_application_1/data/aarti_data.dart';
import 'package:flutter_application_1/models/aarti_sequence.dart';
import 'package:flutter_application_1/services/library.dart';
import 'package:flutter_application_1/services/local_sync.dart';
import 'package:flutter_test/flutter_test.dart';

// Run with: flutter test

Future<void> waitFor(bool Function() ready) async {
  for (var i = 0; i < 100 && !ready(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

void main() {
  test('every Aarti has its own id', () {
    expect({for (final aarti in aartis) aarti.id}.length, aartis.length);
  });

  test('every Aarti belongs to a category on the home screen', () {
    final names = {for (final category in categories) category.name};
    for (final aarti in aartis) {
      expect(names, contains(aarti.category), reason: aarti.name);
    }
  });

  test('a sequence is the same after saving and loading', () {
    const sequence = AartiSequence(name: 'Wadi', aartiIds: ['b', 'a']);
    final loaded = AartiSequence.fromJson(sequence.toJson());
    expect(loaded.name, 'Wadi');
    expect(loaded.aartiIds, ['b', 'a']);
  });

  test('a sequence keeps its order and skips unknown ids', () {
    final list = aartisOfSequence(
      AartiSequence(
        name: 'x',
        aartiIds: [aartis.last.id, 'missing', aartis.first.id],
      ),
    );
    expect(
      [for (final aarti in list) aarti.id],
      [aartis.last.id, aartis.first.id],
    );
  });

  test('offline group: a member follows the host', () async {
    final host = LocalHost();
    await host.start('one', port: 4747);
    final member = LocalMember('127.0.0.1', port: 4747);

    await member.connect();
    await waitFor(() => member.aartiId == 'one');
    expect(member.aartiId, 'one');
    expect(member.status, LocalStatus.connected);
    await waitFor(() => host.memberCount == 1);
    expect(host.memberCount, 1);

    host.show('two');
    await waitFor(() => member.aartiId == 'two');
    expect(member.aartiId, 'two');

    await host.stop();
    await waitFor(() => member.status == LocalStatus.ended);
    expect(member.status, LocalStatus.ended);
    await member.close();
  });

  test('offline group: a member reconnects when the host appears', () async {
    final member = LocalMember('127.0.0.1', port: 4748);
    await member.connect(); // Nobody is hosting yet.
    expect(member.status, LocalStatus.lost);

    final host = LocalHost();
    await host.start('one', port: 4748);
    await waitFor(() => member.status == LocalStatus.connected);
    await waitFor(() => member.aartiId == 'one');
    expect(member.aartiId, 'one');

    await member.close();
    await host.stop();
  });
}
