/*
 * Copyright (c) 2026 roleo.
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, version 3.
 *
 * This program is distributed in the hope that it will be useful, but
 * WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU
 * General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program. If not, see <http://www.gnu.org/licenses/>.
 */

/*
 * A RTSPServer that offers the audio backchannel only to the clients that ask
 * for it with the ONVIF feature tag (ONVIF Streaming Specification, 5.3)
 */

#include "RTSPServer_BC.hh"

#include <cstdio>
#include <cstring>
#include <string>
#include <strings.h>

// Look for the backchannel tag in the "Require:" headers of the request.
// Header names are case-insensitive and a header can list several tags.
static Boolean requiresBackChannel(char const* request) {
    size_t const tagLen = strlen(ONVIF_BACKCHANNEL_TAG);

    char const* line = strstr(request, "\r\n"); // skip the request line
    while (line != NULL) {
        line += 2;
        char const* end = strstr(line, "\r\n");
        if (end == NULL || end == line) break; // end of the headers

        if (strncasecmp(line, "Require:", 8) == 0) {
            char const* p = line + 8;
            while (p < end) {
                while (p < end && (*p == ' ' || *p == '\t' || *p == ',')) ++p;
                char const* tag = p;
                while (p < end && *p != ' ' && *p != '\t' && *p != ',') ++p;
                if ((size_t)(p - tag) == tagLen &&
                        strncasecmp(tag, ONVIF_BACKCHANNEL_TAG, tagLen) == 0) return True;
            }
        }
        line = end;
    }

    return False;
}

////////// RTSPServer_BC //////////

RTSPServer_BC* RTSPServer_BC::createNew(UsageEnvironment& env, Port ourPort,
                                        UserAuthenticationDatabase* authDatabase,
                                        unsigned reclamationSeconds) {
    int ourSocketIPv4 = setUpOurSocket(env, ourPort, AF_INET);
    int ourSocketIPv6 = setUpOurSocket(env, ourPort, AF_INET6);
    if (ourSocketIPv4 < 0 && ourSocketIPv6 < 0) return NULL;

    return new RTSPServer_BC(env, ourSocketIPv4, ourSocketIPv6, ourPort,
                             authDatabase, reclamationSeconds);
}

RTSPServer_BC::RTSPServer_BC(UsageEnvironment& env, int ourSocketIPv4, int ourSocketIPv6,
                             Port ourPort, UserAuthenticationDatabase* authDatabase,
                             unsigned reclamationSeconds)
    : RTSPServer(env, ourSocketIPv4, ourSocketIPv6, ourPort, authDatabase, reclamationSeconds) {
}

RTSPServer_BC::~RTSPServer_BC() {
}

GenericMediaServer::ClientConnection*
RTSPServer_BC::createNewClientConnection(int clientSocket, struct sockaddr_storage const& clientAddr) {
    return new RTSPClientConnection_BC(*this, clientSocket, clientAddr);
}

////////// RTSPServer_BC::RTSPClientConnection_BC //////////

RTSPServer_BC::RTSPClientConnection_BC
::RTSPClientConnection_BC(RTSPServer& ourServer, int clientSocket,
                          struct sockaddr_storage const& clientAddr)
    : RTSPClientConnection(ourServer, clientSocket, clientAddr) {
}

RTSPServer_BC::RTSPClientConnection_BC::~RTSPClientConnection_BC() {
}

void RTSPServer_BC::RTSPClientConnection_BC
::handleCmd_DESCRIBE(char const* urlPreSuffix, char const* urlSuffix, char const* fullRequestStr) {
    Boolean offerBackChannel = requiresBackChannel(fullRequestStr);

    RTSPClientConnection::handleCmd_DESCRIBE(urlPreSuffix, urlSuffix, fullRequestStr);

    // Work on the response of this client: the subsessions are shared, and the
    // generation of the SDP can run the event loop and serve other clients
    if (!offerBackChannel) removeBackChannel();
}

void RTSPServer_BC::RTSPClientConnection_BC::removeBackChannel() {
    std::string const response((char const*)fResponseBuffer);
    size_t const headersEnd = response.find("\r\n\r\n");
    if (response.compare(0, 12, "RTSP/1.0 200") != 0 || headersEnd == std::string::npos) return;

    // Copy the SDP without the media sections of the backchannel
    std::string sdp;
    size_t pos = headersEnd + 4;
    while (pos < response.size()) {
        size_t next = response.find("\r\nm=", pos);
        next = (next == std::string::npos) ? response.size() : next + 2;
        std::string const section = response.substr(pos, next - pos);
        if (section.compare(0, 2, "m=") != 0 || section.find("\r\na=sendonly\r\n") == std::string::npos)
            sdp += section;
        pos = next;
    }

    std::string headers = response.substr(0, headersEnd + 4);
    char const* const lengthName = "\r\nContent-Length: ";
    size_t const length = headers.find(lengthName);
    if (length == std::string::npos) return;
    size_t const value = length + strlen(lengthName);
    char sdpSize[16];
    snprintf(sdpSize, sizeof sdpSize, "%u", (unsigned)sdp.size());
    headers.replace(value, headers.find("\r\n", value) - value, sdpSize);

    // It's never longer than the original response
    snprintf((char*)fResponseBuffer, sizeof fResponseBuffer, "%s%s", headers.c_str(), sdp.c_str());
}
