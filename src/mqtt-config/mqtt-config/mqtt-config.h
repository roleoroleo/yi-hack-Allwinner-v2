/**
 * @file mqtt-config.h
 * @brief mqtt-config: settings and PTZ commands from MQTT.
 *
 * Settings: section "mqtt" of system.json; changes saved with avd_conf.sh
 * (avd_settings.h).
 */
#include <signal.h>
#include <stdlib.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <sys/types.h>
#include <time.h>
#include <unistd.h>
#include <errno.h>
#include "config.h"
#include "validate.h"

#define MQTT_CONF_FILE    "/tmp/sd/yi-hack/etc/mqttv4.conf"
#define CONF_FILE_PATH    "/tmp/sd/yi-hack/etc"
#define CONF2MQTT_SCRIPT  "/tmp/sd/yi-hack/script/conf2mqtt.sh"  /**< publishes the settings of a page */
#define CA_CERT           "/tmp/sd/yi-hack/etc/mqtt/ca.crt"       /**< CA certificate of the broker (TLS) */
#define CLIENT_CERT       "/tmp/sd/yi-hack/etc/mqtt/client.crt"   /**< client certificate (mutual TLS, optional) */
#define CLIENT_KEY        "/tmp/sd/yi-hack/etc/mqtt/client.key"   /**< key of the client certificate */

typedef struct
{
    char       *user;               /**< user name; NULL or empty: no authentication */
    char       *password;           /**< password */
    char        host[128];          /**< broker address (key ip) */
    char        bind_address[128];  /**< local address (0.0.0.0) */
    int         port;               /**< broker port */
    int         tls;                /**< 1: TLS (wolfMQTT only) */
    int         keepalive;          /**< keep alive, s */
    int         qos;                /**< QoS of the subscription */
    char       *client_id;          /**< client id: "<client_id>_c" */
    char       *mqtt_prefix_cmnd;   /**< subscribed topic: "<prefix>/cmnd/#" */
} mqtt_conf_t;

/** A message */
typedef struct
{
    char* topic;    /**< topic */
    char* msg;      /**< payload */
    int len;        /**< length of the payload */
} mqtt_msg_t;

/**
 * @brief SIGINT and SIGTERM handler: stops the main loop.
 * @param s the signal
 */
void handle_signal(int s);
/**
 * @brief Takes one setting of the section "mqtt" (handler of avd_settings_read()).
 * @param key ip, port, user, password, client_id, prefix, tls, keepalive or qos
 *            (others ignored)
 * @param value the value as text (booleans as yes/no)
 */
void handle_config(const char *key, const char *value);
/**
 * @brief Frees the strings of the settings.
 * @param conf the settings, or NULL
 * @return 0
 */
int mqtt_free_conf(mqtt_conf_t *conf);
/**
 * @brief Sets the defaults and reads the section "mqtt" of system.json.
 * @param conf the settings
 * @return 0 on success, -1 if system.json can't be read
 */
int mqtt_init_conf(mqtt_conf_t *conf);
void mqtt_check_connection();
int mqtt_connect();
void stop_mqtt(void);
