#!/bin/sh
set -eu
cd "$(dirname "$0")/../../../.."
temporary_directory=$(mktemp -d)
trap 'rm -f "$temporary_directory/test.c" "$temporary_directory/logging-off.exe" "$temporary_directory/logging-on.exe"; rmdir "$temporary_directory"' EXIT
{
	cat <<'EOF'
#include <assert.h>
#include <stdbool.h>
static unsigned int log_count;
static unsigned int side_effects;
struct test_task { int pid; };
#define current (&((struct test_task){ .pid = 123 }))
#define current_uid() ((struct { unsigned int val; }){ .val = 10000 })
#define DEFINE_STATIC_KEY_TRUE(name) bool name = true
#define static_branch_likely(value) (*(value))
static inline __attribute__((format(printf, 1, 2)))
void record_log(const char *format, ...)
{
	(void)format;
	log_count++;
}
#define pr_info(...) record_log(__VA_ARGS__)
#define pr_err(...) record_log(__VA_ARGS__)
#define pr_info_ratelimited(...) record_log(__VA_ARGS__)
#define pr_err_ratelimited(...) record_log(__VA_ARGS__)
EOF
	awk '/^#ifdef CONFIG_KSU_SUSFS_ENABLE_LOG$/ { emitting = 1 }
		emitting { print; if ($0 == "#endif") exit }' fs/susfs.c
	cat <<'EOF'
static void emit_test_logs(void)
{
	SUSFS_LOGI("%u\n", ++side_effects);
	SUSFS_LOGE("%u\n", ++side_effects);
	SUSFS_LOGI_RL("%u\n", ++side_effects);
	SUSFS_LOGE_RL("%u\n", ++side_effects);
}
int main(void)
{
	emit_test_logs();
#ifdef CONFIG_KSU_SUSFS_ENABLE_LOG
	assert(log_count == 4 && side_effects == 4);
	susfs_is_log_enabled = false;
	emit_test_logs();
	assert(log_count == 4 && side_effects == 4);
#else
	assert(log_count == 0 && side_effects == 0);
#endif
	return 0;
}
EOF
} > "$temporary_directory/test.c"
"${HOSTCC:-cc}" -std=gnu11 -Wall -Wextra -Werror "$temporary_directory/test.c" -o "$temporary_directory/logging-off.exe"
"$temporary_directory/logging-off.exe"
"${HOSTCC:-cc}" -std=gnu11 -Wall -Wextra -Werror -DCONFIG_KSU_SUSFS_ENABLE_LOG=1 "$temporary_directory/test.c" -o "$temporary_directory/logging-on.exe"
"$temporary_directory/logging-on.exe"
printf 'SUSFS logging enabled/disabled checks passed\n'
