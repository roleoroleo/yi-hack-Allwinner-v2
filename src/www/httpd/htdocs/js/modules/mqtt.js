var APP = APP || {};

APP.mqtt = (function($) {

    function init() {
        registerEventHandler();
        fetchConfigs();
    }

    function registerEventHandler() {
        $(document).on("click", '#button-save', function(e) {
            saveConfigs();
        });
    }

    function fetchConfigs() {
        loadingStatusElem = $('#loading-status');
        loadingStatusElem.text("Loading...");
        var toLoad = 2;
        function pageLoaded() {
            if (--toLoad == 0) {
                loadingStatusElem.fadeOut(500);
                $('#button-save').prop('disabled', false);
            }
        }
        // the empty fields would overwrite the settings
        $('#button-save').prop('disabled', true);

        $.ajax({
            type: "GET",
            url: 'cgi-bin/get_configs.sh?conf=mqtt',
            dataType: "json",
            success: function(response) {
                if (response.error) {
                    loadingStatusElem.text("Error while loading");
                    return;
                }
                pageLoaded();

                $.each(response, function(key, state) {
                    if (key == "MQTT_PASSWORD")
                        $('input[type="password"][data-key="' + key + '"]').prop('value', state);
                    else
                        $('input[type="text"][data-key="' + key + '"]').prop('value', state);
                });
            },
            error: function(response) {
                loadingStatusElem.text("Error while loading");
                console.log('error', response);
            }
        });

        $.ajax({
            type: "GET",
            url: 'cgi-bin/get_configs.sh?conf=system',
            dataType: "json",
            success: function(response) {
                if (response.error) {
                    loadingStatusElem.text("Error while loading");
                    return;
                }

                $.each(response, function(key, state) {
                    if (key == "MQTT")
                        $('input[type="checkbox"][data-key="' + key + '"]').prop('checked', state === 'yes');
                });
                pageLoaded();
            },
            error: function(response) {
                loadingStatusElem.text("Error while loading");
                console.log('error', response);
            }
        });
    }

    function saveConfigs() {
        var saveStatusElem;

        let configs = {};
        let configsSystem = {};

        saveStatusElem = $('#save-status');
        saveStatusElem.text("Saving...");

        $('.configs-switch input[type="text"]').each(function() {
            configs[$(this).attr('data-key')] = $(this).prop('value');
        });

        $('.configs-switch input[type="password"]').each(function() {
            configs[$(this).attr('data-key')] = $(this).prop('value');
        });

        configsSystem["MQTT"] = $("#enable-mqtt").prop('checked') ? 'yes' : 'no';

        $.ajax({
            type: "POST",
            url: 'cgi-bin/set_configs.sh?conf=mqtt',
            data: JSON.stringify(configs),
            dataType: "json",
            success: function(response) {
                if (response && response.error === "false")
                    saveSystem(response.message || "Saved");
                else
                    saveStatusElem.text((response && response.message) || "Error while saving");
            },
            error: function(response) {
                saveStatusElem.text("Error while saving");
                console.log('error', response);
            }
        });

        // after mqttv4.conf: savedText is the result to show if this one is saved too
        function saveSystem(savedText) {
            $.ajax({
                type: "POST",
                url: 'cgi-bin/set_configs.sh?conf=system',
                data: JSON.stringify(configsSystem),
                dataType: "json",
                success: function(response) {
                    if (response && response.error === "false")
                        saveStatusElem.text(savedText);
                    else
                        saveStatusElem.text("Error while saving");
                },
                error: function(response) {
                    saveStatusElem.text("Error while saving");
                    console.log('error', response);
                }
            });
        }
    }

    return {
        init: init
    };

})(jQuery);