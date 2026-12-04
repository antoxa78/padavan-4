<!DOCTYPE html>
<html>
<head>
<title><#Web_Title#> - <#menu5_6_1#></title>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8">
<meta http-equiv="Pragma" content="no-cache">
<meta http-equiv="Expires" content="-1">

<link rel="shortcut icon" href="images/favicon.ico">
<link rel="icon" href="images/favicon.png">
<link rel="stylesheet" type="text/css" href="/bootstrap/css/bootstrap.min.css">
<link rel="stylesheet" type="text/css" href="/bootstrap/css/main.css">

<script type="text/javascript" src="/jquery.js"></script>
<script type="text/javascript" src="/state.js"></script>
<script type="text/javascript" src="/general.js"></script>
<script type="text/javascript" src="/popup.js"></script>
<script>
var $j = jQuery.noConflict();

function initial(){
	show_banner(2);
	show_menu(5,7,3);
	show_footer();

	if(sw_mode == '1' || sw_mode == '3'){
		showhide_div('wl_rt', 1);
		showhide_div('rt_wo_nat', 0);
	}else if(sw_mode == '4'){
		showhide_div('wl_rt', 0);
		showhide_div('rt_wo_nat', 1);
	}

	setScenerion(sw_mode);

	var o1 = document.form.sw_mode;
	var vd = support_btn_mode();
	o1[0].disabled = vd;
	o1[1].disabled = vd;
	o1[2].disabled = vd;
	document.form.button.disabled = vd;
}

function saveMode(){
	var o1 = document.form.sw_mode;
	if(sw_mode == '1'){
		if(o1[0].checked == true){
			alert("<#op_already_configured#>");
			return false;
		}
	}else if(sw_mode == '4'){
		if(o1[1].checked == true){
			alert("<#op_already_configured#>");
			return false;
		}
	}else if(sw_mode == '3'){
		if(o1[2].checked == true){
			alert("<#op_already_configured#>");
			return false;
		}
	}

	showLoading();

	document.form.action_mode.value = " Apply ";
	document.form.current_page.value = "Advanced_OperationMode_Content.asp";
	document.form.next_page.value = "";

	document.form.submit();
}

function done_validating(action){
	refreshpage();
}

function setScenerion(mode){
	if(mode == '1' || mode == '4'){
		$j("#radio2").hide();
		$j("#Internet_span").css("display", "");
		$j("#ap-line").css("display", "none");
		$j(".AP").hide();
		$j("#mode_desc").html("<#OP_GW_desc1#> <#OP_GW_desc2#>");
		$j("#nextButton").attr("value","<#CTL_next#>");
	}
	else if(mode == '3'){
		$j("#radio2").css("display", "none");
		$j("#Internet_span").css("display", "");
		$j("#ap-line").css("display", "none");
		$j(".AP").show();
		$j("#mode_desc").html("<#OP_AP_desc1#> <#OP_AP_desc2#>");
		$j("#nextButton").attr("value","<#CTL_next#>");
	}
}

</script>

<style>
table {width: 100%;}
table td {text-align: center; }

/* Operation Mode page */
.opm-body {padding: 16px 16px 0;}

.opm-modes {display: flex; margin: 0 -6px 12px;}
.opm-modes > div {flex: 1; min-width: 0; padding: 0 6px;}
.opm-mode {display: block; position: relative; height: 100%; margin: 0; cursor: pointer;}
.opm-mode input[type="radio"] {position: absolute; z-index: 1; top: 17px; left: 14px; margin: 0;}
.opm-card {
    display: block; box-sizing: border-box; height: 100%;
    padding: 13px 14px 13px 38px;
    border: 1px solid #d5d5d5; border-radius: 6px;
    background: #fff; color: #444; font-weight: bold; line-height: 20px;
    transition: border-color .15s, background-color .15s, box-shadow .15s;
}
.opm-mode:hover .opm-card {border-color: #8fbfe3;}
.opm-mode input:checked + .opm-card {border-color: #0077cc; background: #eef6fd; color: #00508c; box-shadow: 0 0 0 1px #0077cc;}
.opm-mode input:focus-visible + .opm-card {outline: 2px solid #0077cc; outline-offset: 3px;}
.opm-mode input:disabled, .opm-mode input:disabled + .opm-card {cursor: not-allowed;}
.opm-mode input:disabled + .opm-card {opacity: .6;}

.opm-panel {border: 1px solid #e1e1e1; border-radius: 6px; background: #fff; overflow: hidden;}
.opm-desc {box-sizing: border-box; min-height: 73px; padding: 14px 18px; border-bottom: 1px solid #ececec; color: #444; line-height: 22px;}
.opm-diagram {padding: 18px 10px 14px;}
.opm-diagram table {margin: 0;}
.opm-diagram td {padding: 0 2px; vertical-align: middle;}
.opm-diagram img {display: inline-block; vertical-align: middle;}
.opm-diagram .opm-arrow img {opacity: .3;}
.opm-diagram .opm-labels td {padding-top: 10px;}
.opm-node {display: inline-block; padding: 2px 10px; border-radius: 10px; background: #f0f0f0; color: #555; font-size: 11px; font-weight: bold; line-height: 16px;}
.opm-node.opm-self {background: #0077cc; color: #fff;}

.opm-note {display: flex; align-items: flex-start; margin-top: 12px; padding: 10px 14px; border: 1px solid #f0dca8; border-radius: 6px; background: #fdf8e8; color: #6b4e0f; line-height: 20px;}
.opm-note i {flex: none; margin: 3px 10px 0 0; opacity: .65;}
.opm-note b {white-space: nowrap;}

.opm-actions {margin-top: 16px; padding: 14px 0; border-top: 1px solid #e1e1e1; text-align: center;}
.opm-actions .btn {width: 219px;}
</style>

</head>

<body onload="initial();" onunLoad="return unload_body();">

<div class="wrapper">
    <div class="container-fluid" style="padding-right: 0px">
        <div class="row-fluid">
            <div class="span3"><center><div id="logo"></div></center></div>
            <div class="span9" >
                <div id="TopBanner"></div>
            </div>
        </div>
    </div>

    <div id="Loading" class="popup_bg"></div>

    <iframe name="hidden_frame" id="hidden_frame" src="" width="0" height="0" frameborder="0"></iframe>

    <form method="post" name="form" id="ruleForm" action="/start_apply.htm" target="hidden_frame">
    <input type="hidden" name="sid_list" value="IPConnection;">
    <input type="hidden" name="group_id" value="">
    <input type="hidden" name="action_mode" value="">
    <input type="hidden" name="prev_page" value="">
    <input type="hidden" name="current_page" value="/Advanced_OperationMode_Content.asp">
    <input type="hidden" name="next_page" value="">
    <input type="hidden" name="flag" value="">
    <input type="hidden" name="lan_ipaddr" value="<% nvram_get_x("", "lan_ipaddr"); %>">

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
                            <h2 class="box_head round_top"><#menu5_6#> - <#t2OP#></h2>
                            <div class="round_bottom">
                                <div class="row-fluid">
                                    <div id="tabMenu" class="submenuBlock"></div>
                                        <div class="opm-body">
                                            <div class="opm-modes">
                                                <div id="wl_rt" style="display:none;">
                                                    <label class="opm-mode">
                                                        <input type="radio" name="sw_mode" class="input" value="1" onclick="setScenerion(1);" <% nvram_match_x("IPConnection", "sw_mode", "1", "checked"); %>>
                                                        <span class="opm-card"><#OP_GW_item#></span>
                                                    </label>
                                                </div>
                                                <div id="rt_wo_nat" style="display:none;">
                                                    <label class="opm-mode">
                                                        <input type="radio" name="sw_mode" class="input" value="4" onclick="setScenerion(4);" <% nvram_match_x("IPConnection", "sw_mode", "4", "checked"); %>>
                                                        <span class="opm-card"><#OP_GW_item#></span>
                                                    </label>
                                                </div>
                                                <div id="wl_ap">
                                                    <label class="opm-mode">
                                                        <input type="radio" name="sw_mode" class="input" value="3" onclick="setScenerion(3);" <% nvram_match_x("IPConnection", "sw_mode", "3", "checked"); %>>
                                                        <span class="opm-card"><#OP_AP_item#></span>
                                                    </label>
                                                </div>
                                            </div>

                                            <div class="opm-panel">
                                                <div id="mode_desc" class="opm-desc" aria-live="polite"><#OP_GW_desc1#></div>

                                                <div id="Senario" class="opm-diagram">
                                                    <table>
                                                        <tr>
                                                            <td><img src="bootstrap/img/wl_device/clients.png" alt=""></td>
                                                            <td class="opm-arrow"><img src="bootstrap/img/wl_device/arrow-left.png" alt=""></td>
                                                            <td><img src="bootstrap/img/wl_device/n56u.png" alt=""></td>
                                                            <td class="AP opm-arrow"><img src="bootstrap/img/wl_device/arrow-left.png" alt=""></td>
                                                            <td class="AP"><img src="bootstrap/img/wl_device/server.png" alt=""></td>
                                                            <td class="opm-arrow"><img src="bootstrap/img/wl_device/arrow-left.png" alt=""></td>
                                                            <td><img src="bootstrap/img/wl_device/globe.png" alt=""></td>
                                                        </tr>
                                                        <tr class="opm-labels">
                                                            <td><span class="opm-node"><#Wireless_Clients#></span></td>
                                                            <td>&nbsp;</td>
                                                            <td><span class="opm-node opm-self"><#Web_Title#></span></td>
                                                            <td class="AP">&nbsp;</td>
                                                            <td class="AP"><span class="opm-node"><#Device_type_02_RT#></span></td>
                                                            <td>&nbsp;</td>
                                                            <td id="Internet_span"><span class="opm-node"><#Internet#></span></td>
                                                        </tr>
                                                    </table>
                                                    <div id="ap-line" style="display: none;position: absolute; margin-left: -10000px"></div>
                                                </div>
                                            </div>

                                            <div class="opm-note">
                                                <i class="icon-warning-sign"></i>
                                                <div>Switching from AP mode to Router mode automatically changes the LAN IP to <b>192.168.2.1</b> if it would overlap the upstream router's subnet. After the reboot, reconnect to <b>http://192.168.2.1/</b>.</div>
                                            </div>

                                            <div class="opm-actions">
                                                <input name="button" type="button" class="btn btn-primary" onClick="saveMode();" value="<#CTL_onlysave#>">
                                            </div>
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
</body>
</html>
