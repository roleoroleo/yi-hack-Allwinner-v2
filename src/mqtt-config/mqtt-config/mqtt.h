/**
 * @file mqtt.h
 * @brief MQTT client of mqtt-config: wolfMQTT (mqtt_wolf.c) or, with
 *        USE_MOSQUITTO, mosquitto (mqtt_mosquitto.c).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <errno.h>
#include <netdb.h>
#include <sys/types.h>
#include <sys/socket.h>

#ifdef USE_MOSQUITTO
#include <mosquitto.h>
#else
#include <wolfmqtt/mqtt_client.h>
#include <wolfmqtt/mqtt_packet.h>
#include <wolfmqtt/mqtt_socket.h>
#include <wolfmqtt/mqtt_types.h>
#endif

//#include <mqttv4.h>

//#define EMPTY_TOPIC         "EMPTY_TOPIC"
#define MQTT_MAX_PACKET_SZ  1024    /**< size of the send and receive buffers (wolfMQTT) */
#define MQTT_PING_INTERVAL  30      /**< longest interval between pings, s */
#define RECONNECT_DELAY     3000    /**< wait before reconnecting, ms */
#define DEFAULT_CON_TIMEOUT 5000    /**< connection timeout, ms */
#define DEFAULT_CMD_TIMEOUT 30000   /**< command timeout, ms */

/**
 * @brief Sets the settings used by the client (kept, not copied).
 * @param conf the settings
 */
void mqtt_set_conf(mqtt_conf_t *conf);
/**
 * @brief Initializes the client library and the client.
 * @return 0 on success, negative on errors
 */
int init_mqtt(void);
/**
 * @brief Disconnects and frees the client (wolfMQTT also unsubscribes).
 */
void stop_mqtt(void);
/**
 * @brief Creates the mosquitto client and sets its callbacks (mosquitto only).
 * @return 0 on success, -1 on errors
 */
int init_mosquitto_instance();
/**
 * @brief Handles the incoming messages; with wolfMQTT it also reconnects
 *        when the connection is lost and pings the broker.
 */
void mqtt_loop(void);
#ifdef USE_MOSQUITTO
void connect_callback(struct mosquitto *mosq, void *obj, int result);
void disconnect_callback(struct mosquitto *mosq, void *obj, int result);
void message_callback(struct mosquitto *mosq, void *obj, const struct mosquitto_message *message);
#endif
/**
 * @brief Publishes a message (QoS 0) on the open connection.
 *
 * Safe from the message handler: with wolfMQTT the message is queued and sent
 * by mqtt_loop() as soon as the handler returns.
 * @param topic the topic
 * @param payload the payload, 0 terminated
 * @param retain 1: retained message
 * @return 0 if sent or queued, -1 otherwise
 */
int mqtt_publish(const char *topic, const char *payload, int retain);
/**
 * @brief Reconnects if the connection is down (mosquitto; nothing with wolfMQTT).
 */
void mqtt_check_connection();
/**
 * @brief Connects to the broker and subscribes \<prefix\>/cmnd/#, retrying until done.
 * @return 0 when connected; -1 (wolfMQTT) if the program is stopping,
 *         -2 (mosquitto) if the credentials can't be set
 */
int mqtt_connect();
