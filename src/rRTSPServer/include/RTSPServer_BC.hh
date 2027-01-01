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

#ifndef _RTSP_SERVER_BC_HH
#define _RTSP_SERVER_BC_HH

#ifndef _RTSP_SERVER_HH
#include "RTSPServer.hh"
#endif

#define ONVIF_BACKCHANNEL_TAG "www.onvif.org/ver20/backchannel"

class RTSPServer_BC: public RTSPServer {
public:
    static RTSPServer_BC* createNew(UsageEnvironment& env, Port ourPort,
                                    UserAuthenticationDatabase* authDatabase = NULL,
                                    unsigned reclamationSeconds = 65);

protected:
    RTSPServer_BC(UsageEnvironment& env, int ourSocketIPv4, int ourSocketIPv6,
                  Port ourPort, UserAuthenticationDatabase* authDatabase,
                  unsigned reclamationSeconds);
    // called only by createNew();
    virtual ~RTSPServer_BC();

    class RTSPClientConnection_BC: public RTSPServer::RTSPClientConnection {
    public:
        RTSPClientConnection_BC(RTSPServer& ourServer, int clientSocket,
                                struct sockaddr_storage const& clientAddr);
        virtual ~RTSPClientConnection_BC();

    protected: // redefined virtual functions
        virtual void handleCmd_DESCRIBE(char const* urlPreSuffix, char const* urlSuffix,
                                        char const* fullRequestStr);

    private:
        void removeBackChannel(); // from the SDP in the response buffer
    };

protected: // redefined virtual functions
    virtual ClientConnection* createNewClientConnection(int clientSocket,
                                                        struct sockaddr_storage const& clientAddr);
};

#endif
