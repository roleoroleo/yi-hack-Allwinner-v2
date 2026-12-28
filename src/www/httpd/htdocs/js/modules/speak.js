var APP = APP || {};

APP.speak = (function($) {

    function init() {
        registerEventHandler();
    }

    function registerEventHandler() {
        $(document).on("click", '#button-speak', function(e) {
            sendText();
        });
        $(document).on("click", '#button-speaker', function(e) {
            sendWav();
        });
    }

    // answer of speak.sh and speaker.sh: {"error":"true|false","description":"..."}
    function send(url, data, statusElem) {
        statusElem.text("Sending...");
        $.ajax({
            url: url,
            type: 'POST',
            contentType: false,
            data: data,
            dataType: "json",
            cache: false,
            processData: false,
            success: function(response) {
                if (response && response.error === "false")
                    statusElem.text("Sent");
                else
                    statusElem.text((response && response.description) || "Error while sending");
            },
            error: function(response) {
                statusElem.text("Error while sending");
                console.log('error', response);
            }
        });
    }

    function sendText() {
        ttsterm = $("input[name='ttsinput']").prop('value');
        ttslang = $("select[name='ttslang']").prop('value');
        ttsvol = $("select[name='ttsvol']").prop('value');
        send("cgi-bin/speak.sh?lang="+ttslang+"&voldb="+ttsvol, ttsterm, $('#speak-status'));
    }

    function sendWav() {
        var fileData = $('#wavfile').prop('files')[0];
        if (!fileData) {
            $('#speaker-status').text("Select a file");
            return;
        }
        var formData = new FormData();
        formData.append('file', fileData);
        wavvol = $("select[name='wavvol']").prop('value');
        send("cgi-bin/speaker.sh?voldb="+wavvol, formData, $('#speaker-status'));
    }

    return {
        init: init
    };

})(jQuery);
