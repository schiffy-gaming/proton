#ifndef NIXOS_PROTON_TOOLS_NATIVE_H
#define NIXOS_PROTON_TOOLS_NATIVE_H

#include <stdbool.h>

typedef struct ProtonLaunchStorage *ProtonLaunchPlan;
typedef struct ProtonFileLockStorage *ProtonFileLock;

ProtonLaunchPlan protonLaunchCreate(const char *executable, const char *directory, const char *log);
bool protonLaunchAddArg(ProtonLaunchPlan plan, const char *argument);
bool protonLaunchAddEnv(ProtonLaunchPlan plan, const char *entry);
int protonLaunchStart(ProtonLaunchPlan plan);
void protonLaunchRelease(ProtonLaunchPlan plan);

int protonPollChild(int pid);
void protonReapChild(int pid);

ProtonFileLock protonLockAcquire(const char *path, bool exclusive);
void protonLockRelease(ProtonFileLock lock);

#endif
