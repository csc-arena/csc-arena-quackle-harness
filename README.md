# CSC Arena Quackle Harness

Headless match runner, Quackle patches, native Qt launcher, and historical audit logs for benchmarking [CSC Engine](https://github.com/csc-arena/csc-engine) (or any compatible line-protocol engine) against Quackle's **Championship Player** (`TorontoPlayer`).

Quackle supplies the opponent, administers the board and tile draws, and verifies the submitted move and score without returning alternatives or allowing retries. The runner gives the engine only the standard board, its rack, bag size, and the combined unseen tile multiset. The opponent's actual rack, bag order, move candidates, and evaluations are not inputs. The lexicon is the only shared playing data: the match runner exports bare words from the same dictionary Quackle uses, with no frequency, playability, or strategy data.

## Build and run

Requirements: Linux, CMake, Make, a C++20 compiler, Python 3, Qt 5 Core development files for Quackle's `makegaddag`, and a sibling checkout of [csc-engine](https://github.com/csc-arena/csc-engine) (default `../csc-engine`). The refereeing executable itself does not need Qt.

From this repository:

```sh
git clone https://github.com/csc-arena/csc-engine ../csc-engine
make -C ../csc-engine build/engine

git clone https://github.com/quackle/quackle ../quackle
git -C ../quackle checkout c2f6538287d078bf131d6e8dbe367e81ba2e6094
patch -d ../quackle -p1 < quackle-audit.patch
patch -d ../quackle -p1 < quackle-wespa.patch
cmake -S ../quackle -B ../quackle/build -DCMAKE_BUILD_TYPE=Release
cmake --build ../quackle/build -j4

make -j2 all build/csw24.txt build/nwl23.txt

cmake -S ../quackle/quacker -B ../quackle/build-qt -DCMAKE_BUILD_TYPE=Release -DQT_VERSION=5
cmake --build ../quackle/build-qt --target makegaddag -j4
harness_dir=$PWD
(cd ../quackle/build-qt && for lexicon in csw24 nwl23; do
  ./makegaddag/makegaddag --alphabet=english \
    -f "$harness_dir/build/$lexicon.txt" -o "../data/lexica/$lexicon.gaddag" || exit
done)

make test
python3 batch.py --seed 1 --games 2 --out games/csw24
```

Override the engine binary path with `--engine /path/to/engine` (or `CSC_ENGINE=/path/to/engine`).

The default is CSW24 with WESPA scoring; use `--lexicon nwl23 --rules naspa` for NWL23/NASPA. Both players use the same lexicon. The runner plays one game at a time and runs each seed twice, swapping who starts. `--games` counts individual games and must be even. Both games have identical opening racks by seat and use the same seeded draw randomness, independently of Quackle's search; later rack contents can differ as moves or exchanges change which tiles are drawn or returned. Quackle's timed search does not guarantee identical moves on replay. Use `--out` for a separate directory when replaying a seed. The optional `--samples` controls lookahead samples per round (default 12; 0 plays the static heuristic).

CSW24 defaults to [WESPA Rules 5.1.4(a)(ii) and 5.2](https://www.wespa.org/docs/WESPA%20Rules-V5.1.pdf): transfer the unplayed rack value from the player holding it to the player going out. NWL23 defaults to NASPA Rules V.A, V.B and V.G: the player going out receives twice the other rack's value without a separate deduction. Under either ruleset, six consecutive passes, exchanges, or successful challenges end the game and each player loses their own rack value. A legal placement resets the count, even if it scores zero. Headless submissions are adjudicated immediately; there are no discretionary challenges or human tournament clocks.

Each GCG records the loaded GADDAG, player settings, and actual Quackle search effort by turn. The opponent uses the unmodified Championship Player candidate policy and its 66-second budget with Quackle's recommended performance worker count. The budget is not a minimum: Quackle returns early if it finishes its built-in candidate/iteration policy. The batch prints the average point spread (engine score minus Quackle score).

## Play in Quackle's native Qt app

After building the GADDAG as above, apply the native GUI patch on top of the two Quackle patches above and build the Qt 5 app (including Qt Widgets):

```sh
patch -d ../quackle -p1 < quackle-native.patch
cmake -S ../quackle/quacker -B ../quackle/build-qt -DCMAKE_BUILD_TYPE=Release -DQT_VERSION=5
cmake --build ../quackle/build-qt --target Quackle -j4
bash play-quackle.sh
```

Set `CSC_ENGINE_DIR` (default `../csc-engine`) or `CSC_ENGINE` (default `$CSC_ENGINE_DIR/build/engine`) and `QUACKLE_DIR` (default `../quackle`) to override paths.

On the display, the launcher opens Quackle and automatically starts a fresh Independent Engine vs. Championship Player game. It uses the standard 15×15 board, CSW24 with a required matching GADDAG, WESPA scoring, and Championship Player's 66-second budget with its recommended performance workers. For NWL23/NASPA, use `bash play-quackle.sh --lexicon nwl23 --rules naspa`. The launcher holds the same exclusive match lock as the headless runner. Use **Game → Save As…** to keep a GCG from the app with the setup and per-turn search notes. Close Quackle before starting another match.

The adapter runs the independent executable once per turn using the same board/rack/unseen protocol and the same 12-sample setting as the benchmark. Quackle validates the submitted move and score and stops on an error; it does not suggest or substitute a move for the engine.
