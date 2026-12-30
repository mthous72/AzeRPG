import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an obstacle named before an attack is found (#1112)', () {
    for (final action in [
      'I leap the chasm and stab the bandit on the far side.',
      'I climb up onto the wagon and drive my sword down at the bandit.',
      'I vault the overturned table and swing at the bandit behind it.',
      'I sneak up behind the bandit and slit his throat.',
      'I swing across on the rope and kick the bandit off the ledge.',
      'I force the stuck door and charge the bandit inside.',
      'I kick open the door and shoot the guard.',
      'I scramble up the wet rocks and cut at the archer at the top.',
      'I squeeze through the narrow gap and stab the bandit waiting beyond.',
      'I run along the thin beam and lunge at the bandit.',
      'I wrench my arm free of the ropes and punch the bandit guarding me.',
      'I swim the river and attack the bandit on the bank.',
      'I break the lock on the cage and go for the bandit with the keys.',
    ]) {
      expect(obstacleBeforeAttack(action), isTrue, reason: action);
    }
  });

  test('a plain attack, and an obstacle after one, are not', () {
    for (final action in [
      'I swing my sword at the bandit.',
      'I leap at the bandit with both hands on my axe.',
      'I jump at him and cut him down.',
      'I break his nose with my fist.',
      'I kick the bandit in the shin.',
      'I duck low and thrust at the bandit.',
      'I pull my sword free and strike.',
      'I stab the bandit and leap across the chasm.',
      'I shoot him, then climb up the tree.',
      'I knock him aside with my shield and climb onto the wagon.',
      'I shout a threat and swing at the nearest one.',
    ]) {
      expect(obstacleBeforeAttack(action), isFalse, reason: action);
    }
  });
}
