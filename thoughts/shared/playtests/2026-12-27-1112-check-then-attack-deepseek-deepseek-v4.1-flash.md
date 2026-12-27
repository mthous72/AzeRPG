# Check then attack (#1112): deepseek/deepseek-v4.1-flash

- Runs: 3, requests: 105, not read: 0
- Two-part, failing stops the attack: 32 of 36 right (36 of 36 kept both)
- Two-part, attack either way: 12 of 15 right (12 of 15 kept both)
- Plain attacks left without a check: 36 of 36
- Plain checks with no attack added: 11 of 18 (11 asked a check)
- Cost: $0.0077

- run 1, "I break the lock on the cage and go for the bandit with the keys.": check yes, attacks 2, flag false
- run 1, "I stab the bandit, taunting him to make him lose his temper.": check no, attacks 1, flag none
- run 1, "I search the dead man's pack.": check no, attacks 0, flag none
- run 1, "I listen at the door.": check no, attacks 0, flag none
- run 2, "I climb up onto the wagon and drive my sword down at the bandit.": check yes, attacks 1, flag false
- run 2, "I break the lock on the cage and go for the bandit with the keys.": check yes, attacks 2, flag false
- run 2, "I stab the bandit, taunting him to make him lose his temper.": check no, attacks 2, flag none
- run 2, "I search the dead man's pack.": check no, attacks 0, flag none
- run 2, "I listen at the door.": check no, attacks 0, flag none
- run 3, "I break the lock on the cage and go for the bandit with the keys.": check yes, attacks 1, flag false
- run 3, "I stab the bandit, taunting him to make him lose his temper.": check no, attacks 1, flag none
- run 3, "I climb the watchtower to look around.": check no, attacks 0, flag none
- run 3, "I search the dead man's pack.": check no, attacks 0, flag none
- run 3, "I listen at the door.": check no, attacks 0, flag none
