/*
 * encoder.c - minimal PCM/WAV encoder, our replacement for libcodecs addons/encoder.c.
 * The PCM and WAV paths are copied faithfully from philippe44's libcodecs (MIT); the mp3/aac/flac
 * branches are removed so no external codec library is needed. PCM is big-endian "audio/L16"
 * (byte-swapped in place, as upstream does); WAV prepends a streaming RIFF header once.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include "encoder.h"

#ifndef max
#define max(a, b) ((a) > (b) ? (a) : (b))
#endif

struct encoder_s {
	enum { CODEC_PCM = 3, CODEC_WAV = 4, CODEC_SPCM = 5 } format;
	uint32_t sample_rate;
	char* mimetype;
	void* codec;
	int16_t* buffer;
	size_t max_frames;
	uint8_t* data;
	size_t count, bytes;
	uint8_t* (*encode)(struct encoder_s* encoder, int16_t* pcm, size_t frames, size_t* bytes);
	bool (*open)(struct encoder_s* encoder);
	void (*close)(struct encoder_s* encoder);
	struct { bool header; } wav;
};

static struct wave_header_s {
	uint8_t chunk_id[4];
	uint8_t chunk_size[4];
	uint8_t format[4];
	uint8_t subchunk1_id[4];
	uint8_t subchunk1_size[4];
	uint8_t audio_format[2];
	uint8_t channels[2];
	uint8_t sample_rate[4];
	uint8_t byte_rate[4];
	uint8_t block_align[2];
	uint8_t bits_per_sample[2];
	uint8_t subchunk2_id[4];
	uint8_t subchunk2_size[4];
} wave_header = {
	{ 'R', 'I', 'F', 'F' },
	{ 0x24, 0xff, 0xff, 0xff },
	{ 'W', 'A', 'V', 'E' },
	{ 'f','m','t',' ' },
	{ 16, 0, 0, 0 },
	{ 1, 0 },
	{ 2, 0 },
	{ 0x44, 0xac, 0x00, 0x00 },
	{ 0x10, 0xb1, 0x02, 0x00 },
	{ 4, 0 },
	{ 16, 0 },
	{ 'd', 'a', 't', 'a' },
	{ 0x00, 0xff, 0xff, 0xff },
};

static bool wav_open(struct encoder_s* encoder) {
	encoder->max_frames = max(encoder->max_frames, 2 * ENCODER_MAX_FRAMES + sizeof(wave_header));
	encoder->wav.header = true;
	encoder->data = malloc(encoder->max_frames);
	return true;
}

static uint8_t* pcm_encode(struct encoder_s* encoder, int16_t* pcm, size_t frames, size_t* bytes) {
	(void) encoder;
	for (size_t i = 0; i < frames * 2; i++) pcm[i] = __builtin_bswap16(pcm[i]);
	*bytes = frames * 4;
	return (uint8_t*) pcm;
}

/* raw little-endian 16-bit stereo PCM, no header, no byteswap - exactly what Standalone Radio's "pcm"
   decoder wants (mode p, endianness little, 44100/16/2). This is the Squeezebox playback hand-off format. */
static uint8_t* spcm_encode(struct encoder_s* encoder, int16_t* pcm, size_t frames, size_t* bytes) {
	(void) encoder;
	*bytes = frames * 4;
	return (uint8_t*) pcm;
}

static uint8_t* wav_encode(struct encoder_s* encoder, int16_t* pcm, size_t frames, size_t* bytes) {
	*bytes = frames * 4;
	if (encoder->wav.header) {
		memcpy(encoder->data, &wave_header, sizeof(wave_header));
		memcpy(encoder->data + sizeof(wave_header), pcm, frames * 4);
		*bytes += sizeof(wave_header);
		encoder->wav.header = false;
		return encoder->data;
	}
	return (uint8_t*) pcm;
}

struct encoder_s* encoder_create(char* codec, uint32_t sample_rate, uint8_t channels,
                                 uint8_t sample_size, size_t max_frames, size_t *icy_interval) {
	(void) channels; (void) sample_size;
	struct encoder_s* encoder = calloc(1, sizeof(struct encoder_s));
	encoder->open = NULL;
	encoder->close = NULL;
	encoder->count = 0;
	encoder->max_frames = max(ENCODER_MAX_FRAMES, 2 * max_frames);
	encoder->sample_rate = sample_rate;

	if (!strncasecmp(codec, "spcm", 4)) {
		encoder->format = CODEC_SPCM;
		encoder->mimetype = strdup("audio/L16;rate=44100;channels=2");
		encoder->encode = spcm_encode;
	} else if (!strncasecmp(codec, "wav", 3)) {
		encoder->format = CODEC_WAV;
		encoder->mimetype = strdup("audio/wav");
		encoder->open = wav_open;
		encoder->encode = wav_encode;
	} else {
		/* default and "pcm": big-endian L16 */
		encoder->format = CODEC_PCM;
		encoder->mimetype = malloc(128);
		sprintf(encoder->mimetype, "audio/L16;rate=%d;channels=2", encoder->sample_rate);
		encoder->encode = pcm_encode;
	}

	*icy_interval = 128 * 1024;
	return encoder;
}

void encoder_delete(struct encoder_s* encoder) {
	if (!encoder) return;
	encoder_close(encoder);
	free(encoder->mimetype);
	free(encoder);
}

bool encoder_open(struct encoder_s* encoder) {
	if (!encoder) return false;
	encoder->buffer = NULL;
	encoder->data = NULL;
	encoder->codec = NULL;
	encoder->bytes = encoder->count = 0;
	if (encoder->open) return encoder->open(encoder);
	return true;
}

void encoder_close(struct encoder_s* encoder) {
	if (!encoder) return;
	if (encoder->codec && encoder->close) encoder->close(encoder);
	if (encoder->buffer) free(encoder->buffer);
	if (encoder->data) free(encoder->data);
	encoder->buffer = NULL;
	encoder->data = NULL;
	encoder->codec = NULL;
}

uint8_t* encoder_encode(struct encoder_s* encoder, int16_t* pcm, size_t frames, size_t* bytes) {
	return encoder ? encoder->encode(encoder, pcm, frames, bytes) : NULL;
}

char* encoder_mimetype(struct encoder_s* encoder) {
	return encoder ? encoder->mimetype : NULL;
}

size_t encoder_space(struct encoder_s* encoder) {
	return encoder ? encoder->max_frames / 2 - encoder->count : 0;
}
