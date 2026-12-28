$(document).on('click', '.password-toggle-btn', function () {
    var $btn = $(this);
    var $wrapper = $btn.closest('.password-field-wrapper');
    var $input = $wrapper.find('.password-input');
    var $icon = $btn.find('.password-toggle-icon');
    var isHidden = $input.attr('type') === 'password';

    $input.attr('type', isHidden ? 'text' : 'password');
    $icon.attr('src', isHidden ? $icon.data('eyeOff') : $icon.data('eye'));
    $icon.attr('alt', isHidden ? 'Hide password' : 'Show password');
    $btn.attr('aria-label', isHidden ? 'Hide password' : 'Show password');
});
