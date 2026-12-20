CXXFLAGS ?= -O3 -DNDEBUG
QUACKLE ?= ../quackle
QUACKLE_DATA ?= $(QUACKLE)/data
QUACKLE_LIB ?= $(QUACKLE)/build/libquackle.a

.PHONY: all test clean
all: build/referee

build:
	mkdir -p $@

build/referee: referee.cpp $(QUACKLE_LIB) $(QUACKLE)/searchaudit.h $(QUACKLE)/test/trademarkedboards.cpp | build
	$(CXX) $(CXXFLAGS) -std=c++20 -I$(QUACKLE) $< $(QUACKLE)/test/trademarkedboards.cpp $(QUACKLE_LIB) -pthread -o $@

build/%.txt: build/referee $(QUACKLE_DATA)/lexica/%.dawg
	$< $(QUACKLE_DATA) $* --words > $@.tmp
	mv $@.tmp $@

build/test-referee: referee_test.cpp referee.cpp $(QUACKLE_LIB) $(QUACKLE)/searchaudit.h $(QUACKLE)/test/trademarkedboards.cpp | build
	$(CXX) $(CXXFLAGS) -UNDEBUG -std=c++20 -I$(QUACKLE) $< $(QUACKLE)/test/trademarkedboards.cpp $(QUACKLE_LIB) -pthread -o $@

test: build/test-referee
	build/test-referee

clean:
	rm -rf build
