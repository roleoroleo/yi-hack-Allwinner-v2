/**
 * @file config.h
 * @brief Reader of KEY=VALUE configuration files.
 *
 * mqtt-config takes only the sizes from here: its settings come from
 * system.json (avd_settings.h).
 */
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <errno.h>
#include <ctype.h>

#define MAX_LINE_LENGTH     512     /**< longest line, and size of the topic buffers */
#define MAX_KEY_LENGTH      128     /**< longest page or key of a command topic */
#define MAX_VALUE_LENGTH    128     /**< longest payload of a command, with the NUL */

/**
 * @brief Sets the function called by config_parse() for every KEY=VALUE.
 * @param f handler(key, value); NULL keeps the current one
 */
void config_set_handler(void (*f)(const char* key, const char* value));
/**
 * @brief Calls the handler for every KEY=VALUE line of a file (lines starting with # skipped).
 * @param fp file opened with open_conf_file(); NULL does nothing
 */
void config_parse(FILE *fp);
/**
 * @brief Replaces the value of a key in a file (through a temporary file).
 * @param filename file to change (made lower case in place)
 * @param key key, case ignored (made upper case in place)
 * @param value new value
 */
void config_replace(char *filename, char *key, char *value);
/**
 * @brief Opens a configuration file for reading.
 * @param filename file name
 * @return the file, NULL on errors (message on stdout)
 */
FILE *open_conf_file(const char* filename);
/**
 * @brief Closes a file opened with open_conf_file().
 * @param fp the file, or NULL
 */
void close_conf_file(FILE *fp);
