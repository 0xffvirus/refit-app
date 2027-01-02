import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/pet/pet.dart';
import 'package:habit_game/pet/pet_painter.dart';
import 'package:habit_game/utils/world.dart';

void main() {
  const world = World.water;

  for (final act in PetAct.values) {
    test('his face is as before after ${act.name}', () async {
      final pet = Pet(x: 0, y: 0);
      var done = false;
      pet.act(act).then((_) => done = true);
      for (var i = 0; i < 60 * 6; i++) {
        pet.step(1 / 60);
      }
      await Future<void>.value();
      expect(done, isTrue);
      for (final j in Joint.values) {
        // His eyes look around by themselves.
        if (j == Joint.px || j == Joint.py) continue;
        expect(pet[j], closeTo(Pet.rest[j]!, 0.05), reason: '$j');
      }
    });
  }

  test('his tongue never shows above his mouth', () async {
    final pet = Pet(x: 0, y: 0)..act(PetAct.tease);
    var seen = 0;
    for (var f = 0; f < 100; f++) {
      pet.step(1 / 60);
      if (f % 6 != 0) continue;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..scale(3)
        ..translate(20, 180);
      PetPainter(pet, world).paint(canvas, const Size(100, 220));
      final image = await recorder.endRecording().toImage(330, 300);
      final data = (await image.toByteData())!;
      int at(int x, int y) => data.getUint32((y * 330 + x) * 4);
      final skin = world.pet.toARGB32() << 8 & 0xFFFFFFFF | 0xFF;
      for (var x = 0; x < 330; x++) {
        final ys = [for (var y = 0; y < 300; y++) at(x, y)];
        final top = ys.indexOf(0xFF8A8AFF);
        if (top < 0) continue;
        seen++;
        if (ys[top - 3] != skin) continue;
        expect(
          ys.skip(top),
          isNot(contains(0x18200AFF)),
          reason: 'his mouth is under his tongue at $x, frame $f',
        );
      }
    }
    expect(seen, greaterThan(0));
  });

  for (final sn in [-20.0, 0.0, 22.0]) {
    test('the shade stays on his snout when it is turned $sn', () async {
      final pet = Pet(x: 0, y: 0, scale: 1)
        ..calm = true
        ..hold({Joint.sn: sn, Joint.head: 0, Joint.lean: 0});
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..drawColor(world.field, BlendMode.src)
        ..scale(4)
        ..translate(0, 220);
      PetPainter(pet, world).paint(canvas, const Size(100, 220));
      final image = await recorder.endRecording().toImage(400, 880);
      final data = (await image.toByteData())!;
      Color at(int x, int y) {
        final i = (y * 400 + x) * 4;
        return Color.fromARGB(
          255,
          data.getUint8(i),
          data.getUint8(i + 1),
          data.getUint8(i + 2),
        );
      }

      var shaded = 0;
      // Between his mouth and his nose, from above the shade down.
      for (var x = 64 * 4; x < 76 * 4; x++) {
        for (var y = 30 * 4; y < 110 * 4; y++) {
          if (at(x, y) != world.petShade) continue;
          shaded++;
          // What is above the shade is the shade or him, never the background.
          expect(at(x, y - 3), isNot(world.field), reason: 'at $x, $y');
        }
      }
      expect(shaded, greaterThan(0));
    });
  }

  test('the iPhone widgets read the pictures the app draws', () {
    final edition = RegExp(r'_edition = (\d+);')
        .firstMatch(
          File('lib/services/widget_service.dart').readAsStringSync(),
        )!
        .group(1);
    final read = RegExp(
      r'_(\d+)"\)',
    ).allMatches(File('ios/HabitGameWidget/Look.swift').readAsStringSync());
    expect(read.map((m) => m.group(1)), [edition, edition]);
  });
}
