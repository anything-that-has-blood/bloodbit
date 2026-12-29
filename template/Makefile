.PHONY: play dev setup check

play:
	sh run.sh --release

dev:
	sh run.sh

setup:
	sh setup.sh

check: setup
	. bloodbit/tools/env.sh && blood test game && blood check game && blood lint game
