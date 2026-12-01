$(function () {
    const topApex = apex.util.getTopApex();
    const currentPage = apex.env.APP_PAGE_ID;
    topApex.jQuery(
        '[id^="PopupLov_' + currentPage + '_"]'
    ).remove();
});