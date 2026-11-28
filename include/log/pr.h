#ifndef LOG_PR_H
#define LOG_PR_H

#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* "file:line: func() level: msg", too wide for the logs  */
#if 0
#include <err.h>
#include <stdio.h>

/* "file:line: func() level: msg"  */
#define pr_fmt(lvl, fmt, ...)                                                 \
  "%s:%d: %s() " lvl ": " fmt, __FILE_NAME__, __LINE__,                       \
      __func__ __VA_OPT__ (, ) __VA_ARGS__

/* stderr is locked so lines from different threads dont mix  */
#define pr_warn(...)                                                          \
  do                                                                          \
    {                                                                         \
      flockfile (stderr);                                                     \
      warn (pr_fmt ("warning", __VA_ARGS__));                                 \
      funlockfile (stderr);                                                   \
    }                                                                         \
  while (0)
#define pr_warnx(...)                                                         \
  do                                                                          \
    {                                                                         \
      flockfile (stderr);                                                     \
      warnx (pr_fmt ("warning", __VA_ARGS__));                                \
      funlockfile (stderr);                                                   \
    }                                                                         \
  while (0)
#define pr_err(eval, ...)                                                     \
  do                                                                          \
    {                                                                         \
      flockfile (stderr);                                                     \
      err (eval, pr_fmt ("error", __VA_ARGS__));                              \
    }                                                                         \
  while (0)
#define pr_errx(eval, ...)                                                    \
  do                                                                          \
    {                                                                         \
      flockfile (stderr);                                                     \
      errx (eval, pr_fmt ("error", __VA_ARGS__));                             \
    }                                                                         \
  while (0)

#ifdef DEBUG
#define pr_debug(...)                                                         \
  do                                                                          \
    {                                                                         \
      flockfile (stderr);                                                     \
      warn (pr_fmt ("debug", __VA_ARGS__));                                   \
      funlockfile (stderr);                                                   \
    }                                                                         \
  while (0)
#define pr_debugx(...)                                                        \
  do                                                                          \
    {                                                                         \
      flockfile (stderr);                                                     \
      warnx (pr_fmt ("debug", __VA_ARGS__));                                  \
      funlockfile (stderr);                                                   \
    }                                                                         \
  while (0)
#else
#define pr_debug(...)                                                         \
  do                                                                          \
    {                                                                         \
      if (0) /* check params on compilation  */                               \
        warn (pr_fmt ("debug", __VA_ARGS__));                                 \
    }                                                                         \
  while (0)
#define pr_debugx(...) pr_debug (__VA_ARGS__)
#endif
#endif

/* just "msg", or "msg: strerror". stderr is locked so lines from different
   threads dont mix  */
#define pr_print(fmt, ...)                                                    \
  do                                                                          \
    {                                                                         \
      flockfile (stderr);                                                     \
      fprintf (stderr, fmt "\n" __VA_OPT__ (, ) __VA_ARGS__);                 \
      funlockfile (stderr);                                                   \
    }                                                                         \
  while (0)
#define pr_perror(fmt, ...)                                                   \
  do                                                                          \
    {                                                                         \
      int pr_errno = errno;                                                   \
                                                                              \
      flockfile (stderr);                                                     \
      fprintf (stderr, fmt ": %s\n" __VA_OPT__ (, ) __VA_ARGS__,              \
               strerror (pr_errno));                                          \
      funlockfile (stderr);                                                   \
    }                                                                         \
  while (0)

#define pr_warn(...) pr_perror (__VA_ARGS__)
#define pr_warnx(...) pr_print (__VA_ARGS__)
#define pr_err(eval, ...)                                                     \
  do                                                                          \
    {                                                                         \
      pr_perror (__VA_ARGS__);                                                \
      exit (eval);                                                            \
    }                                                                         \
  while (0)
#define pr_errx(eval, ...)                                                    \
  do                                                                          \
    {                                                                         \
      pr_print (__VA_ARGS__);                                                 \
      exit (eval);                                                            \
    }                                                                         \
  while (0)

#ifdef DEBUG
#define pr_debug(...) pr_perror (__VA_ARGS__)
#define pr_debugx(...) pr_print (__VA_ARGS__)
#else
#define pr_debug(...)                                                         \
  do                                                                          \
    {                                                                         \
      if (0) /* check params on compilation  */                               \
        pr_perror (__VA_ARGS__);                                              \
    }                                                                         \
  while (0)
#define pr_debugx(...) pr_debug (__VA_ARGS__)
#endif

#endif /* LOG_PR_H  */
