<!-- SQM page based on vendor firmware -->
<!DOCTYPE html>
<html>
<head>
    <title>
        <#Web_Title#> - SQM QoS
    </title>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8">
<meta http-equiv="Pragma" content="no-cache">
<meta http-equiv="Expires" content="-1">

<link rel="shortcut icon" href="images/favicon.ico">
<link rel="icon" href="images/favicon.png">
<link rel="stylesheet" type="text/css" href="/bootstrap/css/bootstrap.min.css">
<link rel="stylesheet" type="text/css" href="/bootstrap/css/main.css">
<link rel="stylesheet" type="text/css" href="/bootstrap/css/engage.itoggle.css">

<style>
.sqm-ui { padding: 16px; }
.sqm-ui .alert { margin: 0 0 14px; }
.sqm-card { background: #fff; border: 1px solid #ddd; border-radius: 4px; margin-bottom: 14px; }
.sqm-card-head { display: flex; align-items: center; justify-content: space-between; min-height: 28px; padding: 6px 14px; border-bottom: 1px solid #e5e5e5; background: #fafafa; border-radius: 4px 4px 0 0; }
.sqm-card-head h3 { margin: 0; font-size: 13px; line-height: 20px; }
.sqm-row { display: flex; align-items: center; justify-content: space-between; padding: 10px 14px; border-top: 1px solid #eee; }
.sqm-card-head + .sqm-row, .sqm-card > .sqm-row:first-child { border-top: 0; }
.sqm-label { flex: 1; min-width: 0; padding-right: 20px; }
.sqm-label label, .sqm-label strong { display: block; margin: 0; font-weight: bold; }
.sqm-hint { display: block; color: #777; font-size: 12px; line-height: 17px; }
.sqm-control { width: 220px; flex: none; }
.sqm-control select, .sqm-control input[type="text"], .sqm-control .input-append { margin: 0; }
.sqm-control select { width: 220px; }
.sqm-control .input-append { display: flex; }
.sqm-control .input-append input[type="text"] { flex: 1; min-width: 0; width: auto; }
.sqm-control .add-on { flex: none; min-width: 44px; text-align: center; }
.sqm-actions { display: flex; align-items: center; padding-top: 2px; }
.sqm-actions .btn { margin-right: 8px; }
.sqm-actions .sqm-push { margin-left: auto; margin-right: 0; }
.sqm-control .main_itoggle { height: 27px; overflow: hidden; }
.sqm-hint code { font-size: 11px; word-break: break-all; }
#bw_calc_dialog { width: 400px; margin-left: -200px; }
#bw_calc_dialog .modal-header h4 { margin: 0; }
#bw_calc_dialog .sqm-row { padding: 6px 0; border: 0; }
#bw_calc_dialog .sqm-control, #bw_calc_dialog .input-append { width: 200px; }
</style>

<script type="text/javascript" src="/jquery.js"></script>
<script type="text/javascript" src="/bootstrap/js/bootstrap.min.js"></script>
<script type="text/javascript" src="/bootstrap/js/engage.itoggle.min.js"></script>
<script type="text/javascript" src="/state.js"></script>
<script type="text/javascript" src="/general.js"></script>
<script type="text/javascript" src="/itoggle.js"></script>
<script type="text/javascript" src="/popup.js"></script>
<script type="text/javascript" src="/help.js"></script>
<script>
var $j = jQuery.noConflict();
<% sqm_status(); %>
        $j(document).ready(function () {
            init_itoggle('sqm_enable');
            init_itoggle('sqm_debug_log');
        });

        function initial() {
            show_banner(2);
            show_menu(5, 19);
            show_footer();
            fill_sqm_status(sqm_status());
            if (typeof sw_mode !== 'undefined' && sw_mode == '3') {
                document.getElementById('sqm_ap_notice').style.display = '';
                var toggle = document.getElementById('sqm_enable_on_of');
                if (toggle) {
                    toggle.style.pointerEvents = 'none';
                    toggle.style.opacity = '0.5';
                    toggle.title = 'SQM/QoS is not supported in AP mode';
                }
                ['sqm_enable_fake', 'sqm_enable_0', 'sqm_enable_1'].forEach(function(id) {
                    var el = document.getElementById(id);
                    if (el) el.disabled = true;
                });
                var btn = document.getElementById('sqm_apply_btn');
                if (btn) {
                    btn.disabled = true;
                    btn.title = 'SQM/QoS is not supported in AP mode';
                }
            }
            showTab(getHash());
        }

        function applyRule() {
        if (typeof sw_mode !== 'undefined' && sw_mode == '3') {
            alert('SQM/QoS is not supported in AP mode. Configure QoS on the main router.');
            return;
        }
        showLoading();
        document.form.action_mode.value = " Restart ";
        document.form.current_page.value = "Advanced_SQM.asp";
        document.form.next_page.value = "";
        document.form.submit();
        }
function fill_sqm_status(status_code){
    var stext = "Unknown";
    if (status_code == 0)
        stext = "<#Running#>";
    else
        stext = "<#Stopped#>";
    $("sqm_status").innerHTML = '<span class="label label-' + (status_code != 0 ? 'warning' : 'success') + '">' + stext + '</span>';
}

var arrHashes = ["cfg", "qdisc", "stats"];
function showTab(curHash){
    var obj = $('tab_sqm_'+curHash.slice(1));
    if (obj == null || obj.style.display == 'none')
        curHash = '#cfg';
    for(var i = 0; i < arrHashes.length; i++){
        if(curHash == ('#'+arrHashes[i])){
            $j('#tab_sqm_'+arrHashes[i]).parents('li').addClass('active');
            $j('#wnd_sqm_'+arrHashes[i]).show();
        }else{
            $j('#wnd_sqm_'+arrHashes[i]).hide();
            $j('#tab_sqm_'+arrHashes[i]).parents('li').removeClass('active');
        }
    }
    window.location.hash = curHash;
}

function getHash(){
    var curHash = window.location.hash.toLowerCase();
    for(var i = 0; i < arrHashes.length; i++){
        if(curHash == ('#'+arrHashes[i]))
            return curHash;
    }
    return ('#'+arrHashes[0]);
}

        function done_validating(action) {
            refreshpage();
        }

    </script>
</head>

<body onload="initial();" onunLoad="return unload_body();">

<div class="wrapper">
    <div class="container-fluid" style="padding-right: 0px">
        <div class="row-fluid">
            <div class="span3">
                <center>
                    <div id="logo"></div>
                </center>
            </div>
            <div class="span9">
                <div id="TopBanner"></div>
            </div>
        </div>
    </div>

    <div id="Loading" class="popup_bg"></div>

    <iframe name="hidden_frame" id="hidden_frame" src="" width="0" height="0" frameborder="0"></iframe>

    <form method="post" name="form" id="ruleForm" action="/start_apply.htm" target="hidden_frame">

        <input type="hidden" name="current_page" value="Advanced_SQM.asp">
        <input type="hidden" name="next_page" value="">
        <input type="hidden" name="next_host" value="">
        <input type="hidden" name="sid_list" value="SqmConf;">
        <input type="hidden" name="group_id" value="">
        <input type="hidden" name="action_mode" value="">
        <input type="hidden" name="action_script" value="">

        <div class="container-fluid">
            <div class="row-fluid">
                <div class="span3">
                    <!--Sidebar content-->
                    <!--=====Beginning of Main Menu=====-->
                    <div class="well sidebar-nav side_nav" style="padding: 0px;">
                        <ul id="mainMenu" class="clearfix"></ul>
                        <ul class="clearfix">
                            <li>
                                <div id="subMenu" class="accordion"></div>
                            </li>
                        </ul>
                    </div>
                </div>

                <div class="span9">
                    <!--Body content-->
                    <div class="row-fluid">
                        <div class="span12">
                            <div class="box well grad_colour_dark_blue">
                                <h2 class="box_head round_top"><i class="icon-tasks icon-white"></i> SQM QoS - Traffic Shaping</h2>
                                <div class="round_bottom">
                                    <div id="tabMenu" class="submenuBlock"></div>
                                    <div class="sqm-ui">
                                        <div class="alert alert-info">
                                            <strong>MT7621 performance note:</strong> for WAN speeds above 500 Mbps, enable hardware QoS and do not manually disable hardware acceleration.
                                        </div>
                                        <div id="sqm_ap_notice" class="alert" style="display:none;">
                                            <strong>AP mode:</strong> SQM/QoS needs a routed WAN interface. This AP bridges traffic to the main router, so SQM cannot control the internet connection reliably. Configure QoS on the main router instead.
                                        </div>
                                        <div style="display:none;">
                                            <#running_status#>
                                            <span id="sqm_status"></span>
                                            <span class="label label-info"><% nvram_get_x("","sqm_qdisc"); %></span>
                                            <span class="label label-info"><% nvram_get_x("","sqm_script"); %></span>
                                        </div>

                                        <div class="sqm-card">
                                            <div class="sqm-card-head"><h3>General</h3></div>
                                            <div class="sqm-row">
                                                <div class="sqm-label">
                                                    <strong>Enable SQM</strong>
                                                </div>
                                                <div class="sqm-control">
                                                    <div class="main_itoggle">
                                                        <div id="sqm_enable_on_of">
                                                            <input type="checkbox" id="sqm_enable_fake"
                                                            <% nvram_match_x("", "sqm_enable", "1", "value=1 checked"); %><% nvram_match_x("", "sqm_enable", "0", "value=0"); %>
                                                            />
                                                        </div>
                                                    </div>
                                                    <div style="position: absolute; margin-left: -10000px;">
                                                        <input type="radio" value="1" name="sqm_enable" id="sqm_enable_1" class="input" <% nvram_match_x("", "sqm_enable", "1", "checked"); %> /> Yes
                                                        <input type="radio" value="0" name="sqm_enable" id="sqm_enable_0" class="input" <% nvram_match_x("", "sqm_enable", "0", "checked"); %> /> No
                                                    </div>
                                                </div>
                                            </div>
                                            <div class="sqm-row">
                                                <div class="sqm-label">
                                                    <label for="sqm_flag">Hardware QoS</label>
                                                </div>
                                                <div class="sqm-control">
                                                    <select name="sqm_flag" id="sqm_flag" class="input">
                                                        <option value="3" <% nvram_match_x("", "sqm_flag", "3", "selected"); %>>Strict P2P mode</option>
                                                        <option value="1" <% nvram_match_x("", "sqm_flag", "1", "selected"); %>>Normal mode</option>
                                                        <option value="2" <% nvram_match_x("", "sqm_flag", "2", "selected"); %>>Disabled</option>
                                                    </select>
                                                </div>
                                            </div>
                                        </div>
                                        <div class="sqm-card">
                                            <div class="sqm-card-head"><h3>Queueing</h3></div>
                                            <div class="sqm-row">
                                                <div class="sqm-label">
                                                    <label for="sqm_qdisc">Queue discipline</label>
                                                </div>
                                                <div class="sqm-control">
                                                    <select name="sqm_qdisc" id="sqm_qdisc" class="input">
                                                        <option value="fq_codel" <% nvram_match_x("","sqm_qdisc", "fq_codel","selected"); %>>fq_codel (*)</option>
                                                        <option value="codel" <% nvram_match_x("","sqm_qdisc", "codel","selected"); %>>codel</option>
                                                        <option value="sfq" <% nvram_match_x("","sqm_qdisc", "sfq","selected"); %>>sfq</option>
                                                        <option value="cake" <% nvram_match_x("","sqm_qdisc", "cake","selected"); %>>cake</option>
                                                    </select>
                                                </div>
                                            </div>
                                            <div class="sqm-row">
                                                <div class="sqm-label">
                                                    <label for="sqm_script">Queue script</label>
                                                </div>
                                                <div class="sqm-control">
                                                    <select name="sqm_script" id="sqm_script" class="input">
                                                        <option value="simple.qos" <% nvram_match_x("","sqm_script", "simple.qos","selected"); %>>simple (*)</option>
                                                        <option value="simplest.qos" <% nvram_match_x("","sqm_script", "simplest.qos","selected"); %>>simplest</option>
                                                        <option value="simplest_tbf.qos" <% nvram_match_x("","sqm_script", "simplest_tbf.qos","selected"); %>>simplest_tbf</option>
                                                        <option value="piece_of_cake.qos" <% nvram_match_x("","sqm_script", "piece_of_cake.qos","selected"); %>>piece_of_cake</option>
                                                        <option value="layer_cake.qos" <% nvram_match_x("","sqm_script", "layer_cake.qos","selected"); %>>layer_cake</option>
                                                    </select>
                                                </div>
                                            </div>
                                        </div>
                                        <div class="sqm-card">
                                            <div class="sqm-card-head"><h3>Bandwidth</h3><a href="#bw_calc_dialog" class="btn btn-mini" data-toggle="modal">Speed calculator</a></div>
                                            <div class="sqm-row">
                                                <div class="sqm-label">
                                                    <label for="sqm_download_mbps">Download bandwidth</label>
                                                    <span class="sqm-hint">80&ndash;95% of measured speed; 1 Mbps = 1024 kbit/s.</span>
                                                </div>
                                                <div class="sqm-control">
                                                    <div class="input-append">
                                                        <input type="text" maxlength="10" class="input" id="sqm_download_mbps" name="sqm_download_mbps" value="<% nvram_get_x("","sqm_download_mbps"); %>"/><span class="add-on">Mbit/s</span>
                                                    </div>
                                                </div>
                                            </div>
                                            <div class="sqm-row">
                                                <div class="sqm-label">
                                                    <label for="sqm_upload_mbps">Upload bandwidth</label>
                                                    <span class="sqm-hint">80&ndash;95% of measured speed. Enter a value below the download speed.</span>
                                                </div>
                                                <div class="sqm-control">
                                                    <div class="input-append">
                                                        <input type="text" maxlength="10" class="input" id="sqm_upload_mbps" name="sqm_upload_mbps" value="<% nvram_get_x("","sqm_upload_mbps"); %>"/><span class="add-on">Mbit/s</span>
                                                    </div>
                                                </div>
                                            </div>
                                        </div>
                                        <div class="sqm-card">
                                            <div class="sqm-card-head"><h3>Logging</h3></div>
                                            <div class="sqm-row">
                                                <div class="sqm-label">
                                                    <strong>Enable logging</strong>
                                                    <span class="sqm-hint"><code>/var/run/sqm/<% nvram_get_x("","sqm_active"); %>.debug.log</code></span>
                                                </div>
                                                <div class="sqm-control">
                                                    <div class="main_itoggle">
                                                        <div id="sqm_debug_log_on_of">
                                                            <input type="checkbox" id="sqm_debug_log_fake"
                                                            <% nvram_match_x("", "sqm_debug_log", "1", "value=1 checked"); %><% nvram_match_x("", "sqm_debug_log", "0", "value=0"); %>
                                                            />
                                                        </div>
                                                    </div>
                                                    <div style="position: absolute; margin-left: -10000px;">
                                                        <input type="radio" value="1" name="sqm_debug_log" id="sqm_debug_log_1" class="input" <% nvram_match_x("", "sqm_debug_log", "1", "checked"); %> /> Yes
                                                        <input type="radio" value="0" name="sqm_debug_log" id="sqm_debug_log_0" class="input" <% nvram_match_x("", "sqm_debug_log", "0", "checked"); %> /> No
                                                    </div>
                                                </div>
                                            </div>
                                            <div class="sqm-row">
                                                <div class="sqm-label">
                                                    <label for="sqm_log_level">Log level</label>
                                                    <span class="sqm-hint">Use debug/trace only for troubleshooting.</span>
                                                </div>
                                                <div class="sqm-control">
                                                    <select name="sqm_log_level" id="sqm_log_level" class="input">
                                                        <option value="0" <% nvram_match_x("","sqm_log_level", "0","selected"); %>>silent</option>
                                                        <option value="1" <% nvram_match_x("","sqm_log_level", "1","selected"); %>>error</option>
                                                        <option value="2" <% nvram_match_x("","sqm_log_level", "2","selected"); %>>warn</option>
                                                        <option value="5" <% nvram_match_x("","sqm_log_level", "5","selected"); %>>info (*)</option>
                                                        <option value="8" <% nvram_match_x("","sqm_log_level", "8","selected"); %>>debug</option>
                                                        <option value="10" <% nvram_match_x("","sqm_log_level", "10","selected"); %>>trace</option>
                                                    </select>
                                                </div>
                                            </div>
                                        </div>
                                        <div class="sqm-actions">
                                            <input id="sqm_apply_btn" class="btn btn-primary sqm-push" style="width: 220px" type="button" value="<#CTL_apply#>" onclick="applyRule()"/>
                                        </div>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </form>
    <div id="footer"></div>
</div>

<!-- speed calculator modal -->
<div class="modal fade hide" id="bw_calc_dialog">
    <div class="modal-header">
        <button type="button" class="close" data-dismiss="modal" aria-label="Close">
            <span aria-hidden="true">&times;</span>
        </button>
        <h4>SQM QoS speed calculator</h4>
    </div>
    <div class="modal-body sqm-calc">
                <div class="sqm-row">
                    <div class="sqm-label"><label for="bw_in_Mbps">Bandwidth</label></div>
                    <div class="sqm-control"><div class="input-append"><input type="text" id="bw_in_Mbps" value="10"><span class="add-on">Mbps</span></div></div>
                </div>
                <div class="sqm-row">
                    <div class="sqm-label"><label for="bw_percent">Percentage</label></div>
                    <div class="sqm-control"><div class="input-append"><input type="text" id="bw_percent" value="95"><span class="add-on">%</span></div></div>
                </div>
                <div class="sqm-row">
                    <div class="sqm-label"><label for="bw_result">Result</label></div>
                    <div class="sqm-control"><div class="input-append"><input type="text" id="bw_result" readonly value=""><span class="add-on">Mbit/s</span></div></div>
                </div>
    </div>
    <div class="modal-footer">
        <button type="button" id="bw_set_down_action" class="btn btn-primary">Set download speed</button>
        <button type="button" id="bw_set_up_action" class="btn btn-primary">Set upload speed</button>
    </div>
</div>
<script>
    (function($) {
        //wait document ready
        $(function() {
            var update_bw_result = function(){
                var bw_val = $('#bw_in_Mbps').val() * $('#bw_percent').val() / 100;
                bw_val = Math.ceil(bw_val);
                $('#bw_result').val(bw_val);
            };
            update_bw_result();
            $('#bw_in_Mbps').keyup(update_bw_result);
            $('#bw_percent').keyup(update_bw_result);
            $('#bw_set_down_action').click(function(){
                $('#sqm_download_mbps').val($('#bw_result').val());
                $('#bw_calc_dialog').modal('hide');
            });
            $('#bw_set_up_action').click(function(){
                $('#sqm_upload_mbps').val($('#bw_result').val());
                $('#bw_calc_dialog').modal('hide');
            });
        });
    })(jQuery);
</script>
</body>
</html>
