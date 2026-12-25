/**
 * @file mqtt-config.h
 * @brief mqtt-config: settings and PTZ commands from MQTT.
 *
 * Settings: etc/mqttv4.conf; the commands change the .conf files of etc or run
 * ipc_cmd (validate.c).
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
#define CONF2MQTT_SCRIPT  "/tmp/sd/yi-hack/script/conf2mqtt.sh"  /**< publishes the settings of a file */
#define CA_CERT           "/tmp/sd/yi-hack/etc/mqtt/ca.crt"       /**< CA certificate of the broker (TLS) */
#define CLIENT_CERT       "/tmp/sd/yi-hack/etc/mqtt/client.crt"   /**< client certificate (mutual TLS, optional) */
#define CLIENT_KEY        "/tmp/sd/yi-hack/etc/mqtt/client.key"   /**< key of the client certificate */

typedef struct
{
    char       *user;               /**< user name; NULL or empty: no authentication */
    char       *password;           /**< password */
    char        host[128];          /**< broker address (MQTT_IP) */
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
 * @brief Takes one setting of mqttv4.conf (handler of config_parse()).
 * @param key MQTT_IP, MQTT_PORT, MQTT_USER, MQTT_PASSWORD, MQTT_CLIENT_ID,
 *            MQTT_PREFIX, MQTT_TLS, MQTT_KEEPALIVE or MQTT_QOS (others ignored)
 * @param value the value as text (MQTT_TLS: 0 or 1)
 */
void handle_config(const char *key, const char *value);
/**
 * @brief Frees the strings of the settings.
 * @param conf the settings, or NULL
 * @return 0
 */
int mqtt_free_conf(mqtt_conf_t *conf);
/**
 * @brief Sets the defaults and reads mqttv4.conf.
 * @param conf the settings
 * @return 0 on success, -1 if mqttv4.conf can't be read
 */
int mqtt_init_conf(mqtt_conf_t *conf);
void mqtt_check_connection();
int mqtt_connect();
void stop_mqtt(void);
