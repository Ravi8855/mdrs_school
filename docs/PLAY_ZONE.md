# MDRS Play Zone — Batch 2015 Arcade

Interactive 4-game arcade built in the Luxury White & Rose Gold theme (PlayZoneScreen), powered by all 36 names from StaticData.batch2015.

## 1. Who Got Caught? (WhoGotCaughtScreen)
- Displays the preset or custom user question **before** spinning so group play builds suspense.
- Custom-painted 36-slice circular wheel (_FriendsWheelPainter) dims picked classmates without repeats until reset.

## 2. 2015 Hostel Squad Maker (SquadMakerScreen)
- Sequentially rolls 3 distinct Batch 2015 classmates for Exam Bench Partner, Midnight Snack Partner, and Last-Over Cricket Hero.
- Supports single-role re-spins and displays a randomized MDRS Squad Verdict with confetti celebration.

## 3. 30-Second Hostel Bell Rush (BellRushScreen)
- 30-second reflex challenge pairing dynamic MDRS prompts with 6 classmate choice buttons (1 valid match + 5 distractors).
- Combo streak bonus (20 + min(streak * 5, 25) pts) with local high score persistence (ell_rush_best_score).

## 4. Name Scramble (NameScrambleScreen)
- Interactive letter-tile unscrambler covering all 36 Batch 2015 names with Undo, Clear, Shuffle, and optional clue toggle (Need Clue?).
- Enforces zero reveal/cheat options: skipping moves to another un-solved friend without revealing the skipped answer, and "Shweta H" preserves its space divider.
