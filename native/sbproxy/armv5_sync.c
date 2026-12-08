/* armv5_sync.c - the memory barrier the ARMv5 toolchain does not supply (__sync_synchronize), on the kernel's own
 * helper; libcurl and wolfSSL call it. Linked into sbproxy.
 *
 * The kernel maps __kuser_memory_barrier at 0xffff0fa0 (kernels since 2.6.15, helper version 3 and up;
 * Documentation/arm/kernel_user_helpers.txt). On a single-processor ARM926 it returns at once.
 */
typedef void (kuser_memory_barrier_fn)(void);
#define kuser_memory_barrier (*(kuser_memory_barrier_fn *)0xffff0fa0)

/* the compiler refuses a C definition of its own builtin's name: the symbol is given by its assembler name */
void k_memory_barrier(void) __asm__("__sync_synchronize");

void k_memory_barrier(void)
{
	kuser_memory_barrier();
}
