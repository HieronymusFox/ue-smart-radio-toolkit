/* custom: the store of remembered browsers (the author's auth_store.inc at
 * 1c3259e, taken as it is apart from these comments and its layout). Only
 * the SHA-256 of each remembered token reaches the file,
 * remembered-browsers.conf in SBWEBSERVER_CONFIG_DIR (on the radio
 * /mnt/storage/standalonebase, a link to /etc/standalonebase). The file is
 * written mode 0600 through a temporary file, fsync and rename; it holds at
 * most SESSION_MAX hashes. A file that is not a plain file of this user, can
 * be read by others, is too long or is malformed is ignored when read, as is
 * a folder others can write to. Included by auth.c after hexval(). */
static int remembered_store_present;
#ifndef _WIN32
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <sys/stat.h>
#include <unistd.h>

#define STORE_MAGIC "SBREMEMBER1\n"
#define STORE_NAME "remembered-browsers.conf"

static int session_directory(int create)
{
	const char *dir = getenv("SBWEBSERVER_CONFIG_DIR");
	if (!dir || !*dir)
		dir = "/mnt/storage/sbwebserver";
	if (create && mkdir(dir, 0700) && errno != EEXIST)
		return -1;
	/* The configured folder may be a link (/mnt/storage/standalonebase ->
	 * /etc/standalonebase); it is resolved once, then the real folder is
	 * checked. The files in it are never followed through a link. */
	char resolved[PATH_MAX];
	if (!realpath(dir, resolved))
		return -1;
	int fd = open(resolved, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
	struct stat st;
	if (fd >= 0 && (fstat(fd, &st) || st.st_uid != geteuid() || (st.st_mode & 0022))) {
		close(fd);
		fd = -1;
	}
	return fd;
}

static int save_sessions(void)
{
	int dir = session_directory(1);
	if (dir < 0)
		return 0;
	unsigned char random[8];
	char temporary[64];
	if (secure_random(random, sizeof random)) {
		close(dir);
		return 0;
	}
	snprintf(temporary, sizeof temporary, ".remembered-%02x%02x%02x%02x%02x%02x%02x%02x.tmp",
		 random[0], random[1], random[2], random[3], random[4], random[5], random[6], random[7]);
	int fd = openat(dir, temporary, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0600);
	if (fd < 0) {
		close(dir);
		return 0;
	}
	char data[16 + SESSION_MAX * 65];
	size_t used = 12;
	memcpy(data, STORE_MAGIC, 12);
	for (int i = 0; i < SESSION_MAX; i++)
		if (A.sessions[i].remembered) {
			for (int j = 0; j < 32; j++) {
				snprintf(data + used, 3, "%02x", A.sessions[i].hash[j]);
				used += 2;
			}
			data[used++] = '\n';
		}
	int ok = 1;
	size_t at = 0;
	while (at < used) {
		ssize_t n = write(fd, data + at, used - at);
		if (n < 0 && errno == EINTR)
			continue;
		if (n <= 0) {
			ok = 0;
			break;
		}
		at += (size_t)n;
	}
	if (ok)
		ok = !fsync(fd);
	if (close(fd))
		ok = 0;
	if (ok)
		ok = !renameat(dir, temporary, dir, STORE_NAME);
	if (ok) {
		remembered_store_present = 1;
		ok = !fsync(dir);
	}
	if (!ok)
		unlinkat(dir, temporary, 0);
	close(dir);
	memset(data, 0, sizeof data);
	return ok;
}

static void load_sessions(void)
{
	remembered_store_present = 0;
	int dir = session_directory(0);
	if (dir < 0)
		return;
	struct stat entry;
	if (!fstatat(dir, STORE_NAME, &entry, AT_SYMLINK_NOFOLLOW))
		remembered_store_present = 1;
	int fd = openat(dir, STORE_NAME, O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
	close(dir);
	if (fd < 0)
		return;
	struct stat st;
	char data[16 + SESSION_MAX * 65];
	size_t got = 0;
	int ok = !fstat(fd, &st) && S_ISREG(st.st_mode) && st.st_uid == geteuid() && !(st.st_mode & 0077) &&
		 st.st_nlink == 1 && st.st_size >= 12 && st.st_size <= 12 + SESSION_MAX * 65;
	while (ok && got < (size_t)st.st_size) {
		ssize_t n = read(fd, data + got, (size_t)st.st_size - got);
		if (n < 0 && errno == EINTR)
			continue;
		if (n <= 0) {
			ok = 0;
			break;
		}
		got += (size_t)n;
	}
	close(fd);
	if (!ok || got < 12 || memcmp(data, STORE_MAGIC, 12) || (got - 12) % 65) {
		memset(data, 0, sizeof data);
		return;
	}
	Session loaded[SESSION_MAX] = { 0 };
	unsigned count = (unsigned)(got - 12) / 65;
	for (unsigned i = 0; i < count && ok; i++) {
		const char *line = data + 12 + i * 65;
		if (line[64] != '\n') {
			ok = 0;
			break;
		}
		for (int j = 0; j < 32; j++) {
			int a = hexval(line[2 * j]), b = hexval(line[2 * j + 1]);
			if (a < 0 || b < 0) {
				ok = 0;
				break;
			}
			loaded[i].hash[j] = (unsigned char)(a * 16 + b);
		}
		loaded[i].remembered = 1;
		loaded[i].serial = i + 1;
	}
	if (ok) {
		memcpy(A.sessions, loaded, sizeof loaded);
		A.serial = count;
	}
	memset(loaded, 0, sizeof loaded);
	memset(data, 0, sizeof data);
}
#else
static int save_sessions(void)
{
	return 0;
}
static void load_sessions(void)
{
}
#endif
