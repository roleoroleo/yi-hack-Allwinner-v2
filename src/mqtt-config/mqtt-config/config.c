/**
 * @file config.c
 * @brief Reader of KEY=VALUE configuration files.
 */
#include "config.h"

/** Handler of config_parse(), set with config_set_handler() */
void (*fconf_handler)(const char* key, const char* value);

/**
 * @brief Converts a string to upper case in place.
 * @param string the string
 */
void ucase(char *string) {
    // Convert to upper case
    char *s = string;
    while (*s) {
        *s = toupper((unsigned char) *s);
        s++;
    }
}

/**
 * @brief Converts a string to lower case in place.
 * @param string the string
 */
void lcase(char *string) {
    // Convert to lower case
    char *s = string;
    while (*s) {
        *s = tolower((unsigned char) *s);
        s++;
    }
}

void config_set_handler(void (*f)(const char* key, const char* value))
{
    if (f != NULL)
        fconf_handler = f;
}

void config_parse(FILE *fp)
{
    char buf[MAX_LINE_LENGTH];
    char key[128];
    char value[128];

    int parsed;

    if (fp == NULL)
        return;

    while (!feof(fp)) {
        fgets(buf, MAX_LINE_LENGTH, fp);
        if (buf[0]!='#') // ignore the comments
        {
            parsed=sscanf(buf, "%127[^=] = %127s", key, value);
            if (parsed==2 && fconf_handler!=NULL)
                (*fconf_handler)(key, value);
        }
    }
}

void config_replace(char *filename, char *key, char *value)
{
    char buf[MAX_LINE_LENGTH];
    char oldkey[128];
    char oldvalue[128];
    char *line;
    int parsed;
    FILE *fps, *fpt;
    char tmpFile[MAX_LINE_LENGTH];
    int found = 0, err = 0;

    lcase(filename);
    ucase(key);

    fps = fopen(filename, "r");
    if (fps == NULL) {
        printf("Can't open file \"%s\": %s\n", filename, strerror(errno));
        return;
    }

    // Same folder of the file, so that rename replaces it in one step
    snprintf(tmpFile, sizeof(tmpFile), "%s.tmp", filename);
    fpt = fopen(tmpFile, "w");
    if (fpt == NULL) {
        printf("Can't open file \"%s\": %s\n", tmpFile, strerror(errno));
        fclose(fps);
        return;
    }

    while (!feof(fps)) {
        line = fgets(buf, MAX_LINE_LENGTH, fps);
        if (line == NULL) break;
        if (buf[0] != '#') {
            parsed = sscanf(buf, "%127[^=] = %127s", oldkey, oldvalue);
            if((parsed == 2) && (strcasecmp(key, oldkey) == 0)) {
                snprintf(buf, sizeof(buf), "%s=%s\n", key, value);
                found = 1;
            }
        }
        if (fputs(buf, fpt) == EOF) err = 1;
    }

    if (fflush(fpt) != 0 || fsync(fileno(fpt)) != 0) err = 1;
    if (fclose(fpt) != 0) err = 1;
    fclose(fps);

    // Keep the old file if the new one is not complete or not changed
    if (err)
        printf("Can't write file \"%s\"\n", tmpFile);
    else if (found && rename(tmpFile, filename) != 0) {
        printf("Can't replace file \"%s\": %s\n", filename, strerror(errno));
        err = 1;
    }
    if (err || !found) remove(tmpFile);
}

FILE *open_conf_file(const char* filename)
{
    FILE *fp;

    fp = fopen(filename, "r");
    if (fp == NULL) {
        printf("Can't open file \"%s\": %s\n", filename, strerror(errno));
        return NULL;
    }

    return fp;
}

void close_conf_file(FILE *fp)
{
    if (fp != NULL)
        fclose(fp);
    fp = NULL;
}
