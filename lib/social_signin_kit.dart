/// Social sign-in and account connection buttons for 35 providers.
///
/// The package renders the buttons and calls your callbacks. Your app
/// supplies the logos and performs authentication.
library;

export 'src/social_login_button.dart'
    show
        SocialButton,
        SocialButtonList,
        SocialLoginButton,
        SocialLoginButtonShape;
export 'src/social_button_models.dart'
    show
        SocialButtonAppearance,
        SocialButtonAppearanceStyle,
        SocialButtonCapabilities,
        SocialButtonLocalizedReason,
        SocialButtonShape,
        SocialButtonSupport;
export 'src/social_login_provider.dart'
    show
        Social,
        SocialLoginGuidance,
        SocialLoginPaletteBasis,
        SocialLoginPurpose,
        SocialLoginProvider,
        SocialLoginProviderData,
        socialLoginProviderData;
