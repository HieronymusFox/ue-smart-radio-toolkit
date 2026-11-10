/* armv5_atomics.c - the atomic compare-and-swap helpers an ARMv5 build needs, done through the Linux kernel's own helper */
/*
 * ARMv5 has no atomic instructions. Linux gives every ARM process a helper at a fixed address
 * (__kuser_cmpxchg, 0xffff0fc0, in kernels since 2.6.12) that swaps a word atomically; it returns 0 when the
 * swap was made. The compiler's runtime in this toolchain does not supply the __sync_* functions for ARMv5,
 * so they are written here on top of that helper. Little-endian only, as the radio is.
 *
 * The compiler reserves the __sync_* names, so each function is written under a k_ name and given its
 * linker name with an asm label.
 */
#ifdef __arm__

typedef int (kuser_cmpxchg_fn)(int oldval, int newval, volatile int *ptr);
#define kuser_cmpxchg (*(kuser_cmpxchg_fn *)0xffff0fc0)

#define EXPORT(sym) __asm__(#sym)

unsigned k_cas4(volatile unsigned *ptr, unsigned oldval, unsigned newval) EXPORT(__sync_val_compare_and_swap_4);
unsigned char k_cas1(volatile unsigned char *ptr, unsigned char oldval, unsigned char newval) EXPORT(__sync_val_compare_and_swap_1);
unsigned short k_cas2(volatile unsigned short *ptr, unsigned short oldval, unsigned short newval) EXPORT(__sync_val_compare_and_swap_2);
unsigned k_add4(volatile unsigned *ptr, unsigned val) EXPORT(__sync_fetch_and_add_4);
unsigned k_sub4(volatile unsigned *ptr, unsigned val) EXPORT(__sync_fetch_and_sub_4);
unsigned k_or4(volatile unsigned *ptr, unsigned val) EXPORT(__sync_fetch_and_or_4);
unsigned k_and4(volatile unsigned *ptr, unsigned val) EXPORT(__sync_fetch_and_and_4);
unsigned k_set4(volatile unsigned *ptr, unsigned val) EXPORT(__sync_lock_test_and_set_4);
unsigned char k_set1(volatile unsigned char *ptr, unsigned char val) EXPORT(__sync_lock_test_and_set_1);
unsigned char k_add1(volatile unsigned char *ptr, unsigned char val) EXPORT(__sync_fetch_and_add_1);
unsigned char k_sub1(volatile unsigned char *ptr, unsigned char val) EXPORT(__sync_fetch_and_sub_1);

unsigned k_cas4(volatile unsigned *ptr, unsigned oldval, unsigned newval)
{
	for (;;) {
		unsigned cur = *ptr;

		if (cur != oldval)
			return cur;
		if (kuser_cmpxchg((int)cur, (int)newval, (volatile int *)ptr) == 0)
			return oldval;
	}
}

/* a byte or half-word is swapped inside the aligned word that holds it */
static unsigned sub_word_cas(volatile void *ptr, unsigned oldval, unsigned newval, unsigned width_mask)
{
	volatile unsigned *word = (volatile unsigned *)((unsigned long)ptr & ~3UL);
	unsigned shift = (unsigned)((unsigned long)ptr & 3UL) * 8;
	unsigned mask = width_mask << shift;

	for (;;) {
		unsigned cur = *word;
		unsigned have = (cur & mask) >> shift;

		if (have != (oldval & width_mask))
			return have;
		if (kuser_cmpxchg((int)cur, (int)((cur & ~mask) | ((newval & width_mask) << shift)), (volatile int *)word) == 0)
			return oldval & width_mask;
	}
}

unsigned char k_cas1(volatile unsigned char *ptr, unsigned char oldval, unsigned char newval)
{
	return (unsigned char)sub_word_cas(ptr, oldval, newval, 0xFF);
}

unsigned short k_cas2(volatile unsigned short *ptr, unsigned short oldval, unsigned short newval)
{
	return (unsigned short)sub_word_cas(ptr, oldval, newval, 0xFFFF);
}

#define FETCH_OP_4(name, expr) \
	unsigned name(volatile unsigned *ptr, unsigned val) \
	{ \
		for (;;) { \
			unsigned cur = *ptr; \
			if (kuser_cmpxchg((int)cur, (int)(expr), (volatile int *)ptr) == 0) \
				return cur; \
		} \
	}

FETCH_OP_4(k_add4, cur + val)
FETCH_OP_4(k_sub4, cur - val)
FETCH_OP_4(k_or4, cur | val)
FETCH_OP_4(k_and4, cur & val)
FETCH_OP_4(k_set4, val)

#define FETCH_OP_1(name, expr) \
	unsigned char name(volatile unsigned char *ptr, unsigned char val) \
	{ \
		for (;;) { \
			unsigned char cur = *ptr; \
			if ((unsigned char)sub_word_cas(ptr, cur, (unsigned char)(expr), 0xFF) == cur) \
				return cur; \
		} \
	}

FETCH_OP_1(k_set1, val)
FETCH_OP_1(k_add1, cur + val)
FETCH_OP_1(k_sub1, cur - val)

#endif /* __arm__ */
