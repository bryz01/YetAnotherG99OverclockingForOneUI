CC ?= clang
CFLAGS = -O2 -Wall -Wextra -std=c11 -D_POSIX_C_SOURCE=200809L
LDFLAGS = -static -s

SRCS = main.c crc_table.c elf_patcher.c
TARGET = kopatch

all: $(TARGET)

$(TARGET): $(SRCS) kopatch.h
	$(CC) $(CFLAGS) $(SRCS) -o $(TARGET) $(LDFLAGS)

# Cross-compile memakai Android NDK (jika build di PC/Linux)
ndk-arm64:
	aarch64-linux-android29-clang $(CFLAGS) $(SRCS) -o kopatch-arm64 $(LDFLAGS)

ndk-arm32:
	armv7a-linux-androideabi29-clang $(CFLAGS) $(SRCS) -o kopatch-arm32 $(LDFLAGS)

clean:
	rm -f $(TARGET) kopatch-arm64 kopatch-arm32
