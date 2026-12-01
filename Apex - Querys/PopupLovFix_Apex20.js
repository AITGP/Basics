$(function () {
    var topApex = (apex.util.getTopApex && apex.util.getTopApex()) || window.top.apex;
    var currentPage = $v('pFlowStepId');
    topApex.jQuery('[id^="PopupLov_' + currentPage + '_"]').remove();
});