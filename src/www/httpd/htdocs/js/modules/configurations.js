var APP = APP || {};

APP.configurations = (function($) {

    var ethCapable = null;

    function init() {
        registerEventHandler();
        fetchConfigs();
        fetchStatus();
    }

    function registerEventHandler() {
        $(document).on("click", '#button-save', function(e) {
            saveConfigs();
        });
    }

    function fetchConfigs() {
        loadingStatusElem = $('#loading-status');
        loadingStatusElem.text("Loading...");

        $.ajax({
            type: "GET",
            url: 'cgi-bin/get_configs.sh?conf=system',
            dataType: "json",
            success: function(response) {
                loadingStatusElem.fadeOut(500);

                $.each(response, function(key, state) {
                    if (key == "HOSTNAME" || key == "TIMEZONE" || key == "TIMELAPSE_DT" || key == "TIMELAPSE_VDT" || key == "NTP_SERVER" || key == "HTTPD_PORT" || key == "RTSP_PORT" || key == "USERNAME")
                        $('input[type="text"][data-key="' + key + '"]').prop('value', state);
                    else if (key == "RTSP_ALT" || key == "RTSP_STREAM" || key == "RTSP_AUDIO" || key=="SWAP_SWAPPINESS")
                        $('select[data-key="' + key + '"]').prop('value', state);
                    else if (key == "PASSWORD" || key == "SSH_PASSWORD")
                        $('input[type="password"][data-key="' + key + '"]').prop('value', state);
                    else if (key == "CRONTAB")
                        $('textarea#' + key).prop('value', state);
                    else
                        $('input[type="checkbox"][data-key="' + key + '"]').prop('checked', state === 'yes');
                });
            },
            error: function(response) {
                console.log('error', response);
            }
        });
    }

    function saveConfigs() {
        var saveStatusElem;
        let configs = {};

        saveStatusElem = $('#save-status');

        saveStatusElem.text("Saving...");

        $('.configs-switch input[type="checkbox"]').each(function() {
            configs[$(this).attr('data-key')] = $(this).prop('checked') ? 'yes' : 'no';
        });

        configs["HOSTNAME"] = $('input[type="text"][data-key="HOSTNAME"]').prop('value');

        //        if(!validateHostname(configs["HOSTNAME"]))
        //        {
        //            saveStatusElem.text("Failed");
        //            alert("Hostname not valid!");
        //            return;
        //        }

        configs["TIMEZONE"] = $('input[type="text"][data-key="TIMEZONE"]').prop('value');
        configs["TIMELAPSE_DT"] = $('input[type="text"][data-key="TIMELAPSE_DT"]').prop('value');
        configs["TIMELAPSE_VDT"] = $('input[type="text"][data-key="TIMELAPSE_VDT"]').prop('value');
        configs["NTP_SERVER"] = $('input[type="text"][data-key="NTP_SERVER"]').prop('value');
        configs["HTTPD_PORT"] = $('input[type="text"][data-key="HTTPD_PORT"]').prop('value');
        configs["RTSP_ALT"] = $('select[data-key="RTSP_ALT"]').prop('value');
        configs["RTSP_STREAM"] = $('select[data-key="RTSP_STREAM"]').prop('value');
        configs["RTSP_AUDIO"] = $('select[data-key="RTSP_AUDIO"]').prop('value');
        configs["RTSP_PORT"] = $('input[type="text"][data-key="RTSP_PORT"]').prop('value');
        configs["USERNAME"] = $('input[type="text"][data-key="USERNAME"]').prop('value');
        configs["PASSWORD"] = $('input[type="password"][data-key="PASSWORD"]').prop('value');
        configs["SSH_PASSWORD"] = $('input[type="password"][data-key="SSH_PASSWORD"]').prop('value');
        configs["CRONTAB"] = $('textarea#CRONTAB').prop('value');
        configs["SYSLOG_SERVER"] = $('input[type="text"][data-key="SYSLOG_SERVER"]').prop('value');
        configs["SWAP_SWAPPINESS"] = $('select[data-key="SWAP_SWAPPINESS"]').prop('value');

        var configData = JSON.stringify(configs);
        var escapedConfigData = configData.replace(/\\/g, "\\")
            .replace(/\\"/g, '\\"');

        $.ajax({
            type: "POST",
            url: 'cgi-bin/set_configs.sh?conf=system',
            data: escapedConfigData,
            dataType: "json",
            success: function(response) {
                if (!response || response.error !== "false") {
                    saveStatusElem.text("Error while saving");
                    return;
                }

                $.ajax({
                    type: "GET",
                    url: "cgi-bin/get_configs.sh?conf=system",
                    cache: false,
                    dataType: "json",
                    success: function(saved) {
                        const unsavedKeys = Object.keys(configs).filter(function(key) {
                            return configs[key] !== undefined && configs[key] !== saved[key];
                        });
                        saveStatusElem.text(unsavedKeys.length
                            ? "Could not verify: " + unsavedKeys.join(", ")
                            : "Saved");
                    },
                    error: function() {
                        saveStatusElem.text("Could not read back saved settings");
                    }
                });
            },
            error: function(response) {
                saveStatusElem.text("Error while saving");
                console.log('error', response);
            }
        });
    }

    function fetchStatus() {
        $.ajax({
            type: "GET",
            url: 'cgi-bin/status.json',
            dataType: "json",
            success: function(response) {
                $.each(response, function(key, state) {
                    if (key == "go2rtc" && state == "no") {
                        $("#RTSP_ALT option[value='go2rtc']").remove();
                    }
                    if (key == "eth") {
                        ethCapable = state === "yes";
                        updateEthOnlyVisibility();
                    }
                });
            },
            error: function(response) {
                console.log('error', response);
            }
        });
    }

    function updateEthOnlyVisibility() {
        if (ethCapable === true)
            $('#row-eth-only').show();
        else
            $('#row-eth-only').hide();
    }

    function validateHostname(hostname) {
        return /^(([a-zA-Z0-9]|[a-zA-Z0-9][a-zA-Z0-9\-]*[a-zA-Z0-9])\.)*([A-Za-z0-9]|[A-Za-z0-9][A-Za-z0-9\-]*[A-Za-z0-9])$/.test(hostname);
    }

    return {
        init: init
    };

})(jQuery);
