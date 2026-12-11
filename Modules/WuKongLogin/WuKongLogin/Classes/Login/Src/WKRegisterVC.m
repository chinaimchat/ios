//
//  WKRegisterVC.m
//  WuKongLogin
//
//  Created by tt on 2020/6/18.
//

#import "WKRegisterVC.h"
#import "WKRegisterVM.h"
#import "WKCountrySelectVC.h"
#import "WKLoginVC.h"
#import "WKRegisterNextVC.h"
#import <Masonry/Masonry.h>
#import <M80AttributedLabel/M80AttributedLabel.h>
typedef enum : NSUInteger {
    CodeStatusNormal, // 正常
    CodeStatusGeting, // 获取中
    CodeStatusCountdown // 倒计时中
} CodeStatus;

static int lastGetCodeTimestamp = 0; // 最后一次获取验证码的时间戳（单位秒）
/// 与 Android 一致：不展示短信验证码输入框，注册时固定传默认码
static const BOOL kWKRegisterHideSMSField = YES;
static NSString * const kWKRegisterDefaultSMSCode = @"123456";

@interface WKRegisterVC ()<UITextFieldDelegate,M80AttributedLabelDelegate>


@property(nonatomic,strong) UIImageView *bgImgView; // 背景图
@property(nonatomic,strong) UILabel *titleLbl; // 欢迎标题

// ---------- 手机号输入相关 ----------
@property(nonatomic,strong) UIView *mobileBoxView; // 手机号输入的box view
@property(nonatomic,strong) UIButton *countryBtn; // 国家区号
@property(nonatomic,strong) UIImageView *downArrowView; // 向下的小箭头
@property(nonatomic,strong) NSString *country;
@property(nonatomic,strong) UIView *countrySpliteLineView; // 分割线
@property(nonatomic,strong) UITextField *mobileTextField; // 手机输入
@property(nonatomic,strong) UIView *mobileBottomLineView; // 手机号底部输入线

// ---------- 短信验证码相关 ----------
@property(nonatomic,strong) UIView *codeBoxView; // 验证码输入的box view
@property(nonatomic,strong) UIView *codeLineView; // 验证码底部输入线
@property(nonatomic,strong) UITextField *codeTextField; // 验证码输入
@property(nonatomic,strong) UIButton *getCodeBtn; // 获取验证码的按钮
@property(nonatomic,assign) CodeStatus status;
@property(nonatomic, strong) NSTimer *codeTimer;
@property(nonatomic) NSInteger countdownSec; //倒计时

// ---------- 密码输入相关 ----------
@property(nonatomic,strong) UIView *passwordBoxView; // 密码输入的box view
@property(nonatomic,strong) UIView *passwordBottomLineView; // 密码底部输入线
@property(nonatomic,strong) UITextField *passwordTextField; // 密码输入
@property(nonatomic,strong) UIButton *eyeBtn; // 眼睛关闭
@property(nonatomic,strong) UIView *confirmPasswordBoxView; // 确认密码box view
@property(nonatomic,strong) UIView *confirmPasswordBottomLineView; // 确认密码底部输入线
@property(nonatomic,strong) UITextField *confirmPasswordTextField; // 确认密码输入

// ---------- 邀请码相关 ----------

@property(nonatomic,strong) UIView *inviteCodeBoxView; // 邀请码box view
@property(nonatomic,strong) UIView *inviteCodeBottomLineView; // 邀请码底部线
@property(nonatomic,strong) UITextField *inviteCodeTextField; // 邀请码输入框


// ---------- 底部相关 ----------
@property(nonatomic,strong) UIButton *registerBtn; // 注册按钮
@property(nonatomic,strong) UILabel *loginTipLbl; // 登录提示
@property(nonatomic,strong) UIButton *toLoginBtn; // 去登录

@property(nonatomic,strong) M80AttributedLabel *privacyLbl; // 隐私条款
@property(nonatomic,strong) UIToolbar *numberInputToolbar;
@property(nonatomic,strong) MASConstraint *registerTopConstraint;

@end

@implementation WKRegisterVC

- (instancetype)init
{
    self = [super init];
    if (self) {
        self.viewModel = [WKRegisterVM new];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    // Do any additional setup after loading the view.
    self.navigationBar.hidden = YES;
     _country = @"86";
    [self.view addSubview:self.bgImgView];
    [self.view addSubview:self.titleLbl];
    
    [self.view addSubview:self.mobileBoxView];
    [self.mobileBoxView addSubview:self.countryBtn];
    [self updateCountryBtnTitle];
    [self.mobileBoxView addSubview:self.downArrowView];
    [self.mobileBoxView addSubview:self.countrySpliteLineView];
    [self.mobileBoxView addSubview:self.mobileTextField];
    [self.mobileBoxView addSubview:self.mobileBottomLineView];
    
    if (!kWKRegisterHideSMSField) {
        [self.view addSubview:self.codeBoxView];
        [self.codeBoxView addSubview:self.codeLineView];
        [self.codeBoxView addSubview:self.codeTextField];
        [self.codeBoxView addSubview:self.getCodeBtn];
    }
    
    [self.view addSubview:self.passwordBoxView];
    [self.passwordBoxView addSubview:self.passwordBottomLineView];
    [self.passwordBoxView addSubview:self.passwordTextField];
    [self.passwordBoxView addSubview:self.eyeBtn];

    [self.view addSubview:self.confirmPasswordBoxView];
    [self.confirmPasswordBoxView addSubview:self.confirmPasswordBottomLineView];
    [self.confirmPasswordBoxView addSubview:self.confirmPasswordTextField];
    
    [self.view addSubview:self.inviteCodeBoxView];
    [self.inviteCodeBoxView addSubview:self.inviteCodeBottomLineView];
    [self.inviteCodeBoxView addSubview:self.inviteCodeTextField];
    
    [self.view addSubview:self.registerBtn];
    [self.view addSubview:self.loginTipLbl];
    [self.view addSubview:self.toLoginBtn];
    
    [self.view addSubview:self.privacyLbl];
    [self setupConstraints];
    self.mobileTextField.inputAccessoryView = self.numberInputToolbar;
    self.codeTextField.inputAccessoryView = self.numberInputToolbar;
    [self applyInviteCodeConfig];
    __weak typeof(self) weakSelf = self;
    [WKApp.shared.remoteConfig requestConfig:^(NSError * _Nullable error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf applyInviteCodeConfig];
        });
    }];
    
}

- (WKBaseVM *)viewModel {
    return [WKRegisterVM new];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self registerKeyboardNotifications];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self unregisterKeyboardNotifications];
    self.view.transform = CGAffineTransformIdentity;
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self.view endEditing:YES];
}


#pragma mark -- 视图初始化

// ---------- 背景图片 ----------
- (UIImageView *)bgImgView {
    if(!_bgImgView) {
        _bgImgView = [[UIImageView alloc] initWithImage:[[WKApp shared] loadImage:@"Background" moduleID:@"WuKongLogin"]];
        _bgImgView.frame = self.view.bounds;
    }
    return _bgImgView;
}

- (UILabel *)titleLbl {
    if(!_titleLbl) {
        NSMutableAttributedString *string = [[NSMutableAttributedString alloc] initWithString:[NSString stringWithFormat:LLang(@"欢迎注册%@"),[WKApp shared].config.appName] attributes: @{NSFontAttributeName: [UIFont fontWithName:@"PingFangSC-Semibold" size: 32],NSForegroundColorAttributeName: [UIColor colorWithRed:49/255.0 green:49/255.0 blue:49/255.0 alpha:1.0]}];
        _titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(30, 83, WKScreenWidth-60, 50)];
        _titleLbl.attributedText = string;
        _titleLbl.textAlignment = NSTextAlignmentLeft;
    }
    return _titleLbl;
}
// ---------- 手机号输入 ----------

- (UIView *)mobileBoxView {
    if(!_mobileBoxView) {
        _mobileBoxView = [[UIView alloc] initWithFrame:CGRectMake(0, 190.0f, WKScreenWidth, 40.0f)];
        //[_mobileBoxView setBackgroundColor:[UIColor redColor]];
    }
    return _mobileBoxView;
}
- (UIButton *)countryBtn {
    if(!_countryBtn) {
        _countryBtn = [[UIButton alloc] initWithFrame:CGRectMake(0.0f, self.mobileBoxView.lim_height/2.0f - 10.0f, 70.0f, 20.0f)];
        
        [[_countryBtn titleLabel] setFont:WKApp.shared.config.defaultFont];
        [_countryBtn setTitleColor:WKApp.shared.config.defaultTextColor forState:UIControlStateNormal];
        _countryBtn.userInteractionEnabled = NO;
        _countryBtn.enabled = NO;
    }
    return _countryBtn;
}
- (UIImageView *)downArrowView {
    if(!_downArrowView) {
        _downArrowView = [[UIImageView alloc] initWithFrame:CGRectMake(self.countryBtn.lim_right-12.0f, self.mobileBoxView.lim_height/2.0f - 6.0f, 12.0f, 12.0f)];
        [_downArrowView setImage:[[WKApp shared] loadImage:@"ArrowDown" moduleID:@"WuKongLogin"]];
        _downArrowView.hidden = YES;
    }
    return _downArrowView;
}
-(void) updateCountryBtnTitle {
    NSString *c = _country.length ? _country : @"86";
    if ([c isEqualToString:@"86"]) {
        [self.countryBtn setTitle:LLang(@"账号") forState:UIControlStateNormal];
    } else {
        [self.countryBtn setTitle:[NSString stringWithFormat:@"+ %@", c] forState:UIControlStateNormal];
    }
}
- (UIView *)countrySpliteLineView {
    if(!_countrySpliteLineView) {
        _countrySpliteLineView = [[UIView alloc] initWithFrame:CGRectMake(self.countryBtn.lim_right+10.0f,self.mobileBoxView.lim_height/2.0f - 5.0f,1,10)];
        _countrySpliteLineView.layer.backgroundColor = [WKApp shared].config.lineColor.CGColor;
       
    }
    return _countrySpliteLineView;
}

-(UITextField*) mobileTextField {
    if(!_mobileTextField) {
        CGFloat left =self.countrySpliteLineView.lim_right+20.0f;
        _mobileTextField = [[UITextField alloc] initWithFrame:CGRectMake(left, self.mobileBoxView.lim_height/2.0f - 20.0f, WKScreenWidth - left - 20.0f, 40.0f)];
        _mobileTextField.placeholder = LLang(@"请输入账号");
        _mobileTextField.keyboardType = UIKeyboardTypePhonePad;
        _mobileTextField.returnKeyType = UIReturnKeyNext;
        _mobileTextField.delegate = self;
    }
    return _mobileTextField;
}

- (UIView *)mobileBottomLineView {
    if(!_mobileBottomLineView) {
        _mobileBottomLineView = [[UIView alloc] initWithFrame:CGRectMake(20.0f, self.mobileBoxView.lim_height, WKScreenWidth-40.0f, 1)];
        _mobileBottomLineView.layer.backgroundColor = [WKApp shared].config.lineColor.CGColor;
    }
    return _mobileBottomLineView;
}

// ---------- 短信验证码相关 ----------

- (UIView *)codeBoxView {
    if(!_codeBoxView) {
        _codeBoxView = [[UIView alloc] initWithFrame:CGRectMake(0, self.mobileBoxView.lim_bottom+20.0f, WKScreenWidth, self.mobileBoxView.lim_height)];
       // [_passwordBoxView setBackgroundColor:[UIColor grayColor]];
    }
    return _codeBoxView;
}

- (UIView *)codeLineView {
    if(!_codeLineView) {
        _codeLineView = [[UIView alloc] initWithFrame:CGRectMake(20.0f, self.codeBoxView.lim_height, WKScreenWidth-40.0f, 1)];
        _codeLineView.layer.backgroundColor = [WKApp shared].config.lineColor.CGColor;
    }
    return _codeLineView;
}
- (UITextField *)codeTextField {
    if(!_codeTextField) {
        _codeTextField = [[UITextField alloc] initWithFrame:CGRectMake(20.0f, self.codeBoxView.lim_height/2.0f - 20.0f, WKScreenWidth-self.codeLineView.lim_left - 80.0f, 40.0f)];
        [_codeTextField setPlaceholder:LLang(@"短信验证码")];
        _codeTextField.keyboardType = UIKeyboardTypePhonePad;
        _codeTextField.returnKeyType = UIReturnKeyNext;
        _codeTextField.delegate = self;
        
    }
    return _codeTextField;
}

- (UIButton *)getCodeBtn {
    if(!_getCodeBtn) {
        CGFloat height = 30.0f;
        _getCodeBtn = [[UIButton alloc] initWithFrame:CGRectMake(self.codeTextField.lim_width, self.codeTextField.lim_top, 80.0f, height)];
        [_getCodeBtn setTitle:LLang(@"获取验证码") forState:UIControlStateNormal];
        [[_getCodeBtn titleLabel] setFont:[UIFont systemFontOfSize:12.0f]];
        [_getCodeBtn setBackgroundColor:[WKApp shared].config.themeColor];
        _getCodeBtn.layer.masksToBounds = YES;
        _getCodeBtn.layer.cornerRadius = 4.0f;
        [_getCodeBtn addTarget:self action:@selector(sendCode) forControlEvents:UIControlEventTouchUpInside];
        
        [WKApp.shared.config setThemeStyleButton:_getCodeBtn];
    }
    return _getCodeBtn;
}

// ---------- 密码输入 ----------

- (UIView *)passwordBoxView {
    if(!_passwordBoxView) {
        CGFloat top = kWKRegisterHideSMSField ? (self.mobileBoxView.lim_bottom + 20.0f) : (self.codeBoxView.lim_bottom + 20.0f);
        _passwordBoxView = [[UIView alloc] initWithFrame:CGRectMake(0, top, WKScreenWidth, self.mobileBoxView.lim_height)];
       // [_passwordBoxView setBackgroundColor:[UIColor grayColor]];
    }
    return _passwordBoxView;
}
- (UIView *)passwordBottomLineView {
    if(!_passwordBottomLineView) {
        _passwordBottomLineView = [[UIView alloc] initWithFrame:CGRectMake(20.0f, self.passwordBoxView.lim_height, WKScreenWidth-40.0f, 1)];
        _passwordBottomLineView.layer.backgroundColor = [WKApp shared].config.lineColor.CGColor;
    }
    return _passwordBottomLineView;
}

- (UITextField *)passwordTextField {
    if(!_passwordTextField) {
        _passwordTextField = [[UITextField alloc] initWithFrame:CGRectMake(20.0f, self.mobileBoxView.lim_height/2.0f - 20.0f, WKScreenWidth-20*2 - 32.0f, 40.0f)];
        [_passwordTextField setPlaceholder:LLang(@"请输入登录密码")];
        _passwordTextField.returnKeyType = UIReturnKeyDone;
        _passwordTextField.secureTextEntry = YES;
        _passwordTextField.delegate = self;
        
    }
    return _passwordTextField;
}
- (UIButton *)eyeBtn {
    if(!_eyeBtn) {
        CGFloat width = 32.0f;
        CGFloat height = 32.0f;
        _eyeBtn = [[UIButton alloc] initWithFrame:CGRectMake(self.view.lim_width - 20.0f - width, self.passwordBoxView.lim_height/2.0f - (height)/2.0f, width, height)];
        [_eyeBtn setImage:[[WKApp shared] loadImage:@"BtnEyeOff" moduleID:@"WuKongLogin"] forState:UIControlStateNormal];
        [_eyeBtn setImage:[[WKApp shared] loadImage:@"BtnEyeOn" moduleID:@"WuKongLogin"] forState:UIControlStateSelected];
        _eyeBtn.imageView.contentMode = UIViewContentModeScaleAspectFit;
        [_eyeBtn setImageEdgeInsets:UIEdgeInsetsMake(height/4.0f, width, height/4.0f,  width)];
        [_eyeBtn addTarget:self action:@selector(passwordLookPressed:) forControlEvents:UIControlEventTouchUpInside];
       // [_eyeBtn setBackgroundColor:[UIColor redColor]];
    }
    return _eyeBtn;
}

- (UIView *)confirmPasswordBoxView {
    if(!_confirmPasswordBoxView) {
        _confirmPasswordBoxView = [[UIView alloc] initWithFrame:CGRectMake(0, self.passwordBoxView.lim_bottom+20.0f, WKScreenWidth, self.passwordBoxView.lim_height)];
    }
    return _confirmPasswordBoxView;
}

- (UIView *)confirmPasswordBottomLineView {
    if(!_confirmPasswordBottomLineView) {
        _confirmPasswordBottomLineView = [[UIView alloc] initWithFrame:CGRectMake(20.0f, self.confirmPasswordBoxView.lim_height, WKScreenWidth-40.0f, 1)];
        _confirmPasswordBottomLineView.layer.backgroundColor = [WKApp shared].config.lineColor.CGColor;
    }
    return _confirmPasswordBottomLineView;
}

- (UITextField *)confirmPasswordTextField {
    if(!_confirmPasswordTextField) {
        _confirmPasswordTextField = [[UITextField alloc] initWithFrame:CGRectMake(20.0f, self.passwordBoxView.lim_height/2.0f - 20.0f, WKScreenWidth-20*2 - 32.0f, 40.0f)];
        [_confirmPasswordTextField setPlaceholder:LLang(@"请再次输入登录密码")];
        _confirmPasswordTextField.returnKeyType = UIReturnKeyDone;
        _confirmPasswordTextField.secureTextEntry = YES;
        _confirmPasswordTextField.delegate = self;
    }
    return _confirmPasswordTextField;
}


// ---------- 邀请码 ----------

- (UIView *)inviteCodeBoxView {
    if(!_inviteCodeBoxView) {
        _inviteCodeBoxView = [[UIView alloc] initWithFrame:CGRectMake(0, self.confirmPasswordBoxView.lim_bottom+20.0f, WKScreenWidth, self.passwordBoxView.lim_height)];
    }
    return _inviteCodeBoxView;
}

- (UITextField *)inviteCodeTextField {
    if(!_inviteCodeTextField) {
        _inviteCodeTextField = [[UITextField alloc] initWithFrame:CGRectMake(20.0f, self.passwordBoxView.lim_height/2.0f - 20.0f, WKScreenWidth-20*2 - 32.0f, 40.0f)];
        
        _inviteCodeTextField.hidden = !WKApp.shared.remoteConfig.inviteCodeSystemOn;
        if(WKApp.shared.remoteConfig.inviteCodeSystemOn) {
            [_inviteCodeTextField setPlaceholder:LLang(@"邀请码（必填）")];
        }else {
            [_inviteCodeTextField setPlaceholder:LLang(@"邀请码（选填）")];
        }
    }
    return _inviteCodeTextField;
}

- (UIView *)inviteCodeBottomLineView {
    if(!_inviteCodeBottomLineView) {
        _inviteCodeBottomLineView = [[UIView alloc] initWithFrame:CGRectMake(20.0f, self.inviteCodeBoxView.lim_height, WKScreenWidth-40.0f, 1)];
        _inviteCodeBottomLineView.layer.backgroundColor = [WKApp shared].config.lineColor.CGColor;
    }
    return _inviteCodeBottomLineView;
}



// ---------- 底部相关 ----------


// 注册
- (UIButton *)registerBtn {
    if(!_registerBtn) {
        CGFloat top = self.passwordBoxView.lim_bottom;
        if(WKApp.shared.remoteConfig.inviteCodeSystemOn) {
            top = self.inviteCodeBoxView.lim_bottom;
        }
        _registerBtn = [[UIButton alloc] initWithFrame:CGRectMake(30.0f,top+82.0f, WKScreenWidth - 60.0f, 40.0f)];
        [_registerBtn setBackgroundColor:[WKApp shared].config.themeColor];
        [_registerBtn setTitle:LLang(@"注册") forState:UIControlStateNormal];
        [_registerBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        _registerBtn.layer.masksToBounds = YES;
        _registerBtn.layer.cornerRadius = 4.0f;
        [_registerBtn addTarget:self action:@selector(registerBtnPressed) forControlEvents:UIControlEventTouchUpInside];
        
        [WKApp.shared.config setThemeStyleButton:_registerBtn];
        
    }
    return _registerBtn;
}

-(UILabel*) loginTipLbl {
    if(!_loginTipLbl) {
        _loginTipLbl = [[UILabel alloc] init];
        [_loginTipLbl setText:LLang(@"已有账号？请")];
        [_loginTipLbl setFont:[UIFont systemFontOfSize:16.0f]];
        [_loginTipLbl setTextColor:[UIColor colorWithRed:153.0f/255.0f green:153.0f/255.0f blue:153.0f/255.0f alpha:1.0]];
        [_loginTipLbl sizeToFit];
        _loginTipLbl.lim_top = self.registerBtn.lim_bottom + 25.0f;
        _loginTipLbl.lim_left = self.view.lim_width/2.0f - _loginTipLbl.lim_width/2.0f - 20.0f;
    }
    return _loginTipLbl;
}

- (UIButton *)toLoginBtn {
    if(!_toLoginBtn) {
        _toLoginBtn = [[UIButton alloc] initWithFrame:CGRectMake(self.loginTipLbl.lim_right, self.loginTipLbl.lim_top-7.2f, 20.0f, 22.0f)];
        [_toLoginBtn setTitle:LLang(@"登录") forState:UIControlStateNormal];
        [_toLoginBtn sizeToFit];
        [_toLoginBtn setTitleColor:[WKApp shared].config.themeColor forState:UIControlStateNormal];
        [[_toLoginBtn titleLabel] setFont:[UIFont systemFontOfSize:16.0f]];
        [_toLoginBtn addTarget:self action:@selector(toLoginPressed) forControlEvents:UIControlEventTouchUpInside];
    }
    return _toLoginBtn;
}

#pragma mark - 事件
// 跳到注册页面
-(void) toLoginPressed{
    [[WKNavigationManager shared] popViewControllerAnimated:YES];
}

// 密码那个小眼睛点击
-(void) passwordLookPressed:(UIButton*)btn {
    btn.selected = !btn.selected;
    _passwordTextField.secureTextEntry = !btn.selected;
    _confirmPasswordTextField.secureTextEntry = !btn.selected;
}
// 国家点击
-(void) countryBtnPressed {
    WKCountrySelectVC *vc = [WKCountrySelectVC new];
    vc.onFinished = ^(NSDictionary *data) {
        self->_country = [data[@"code"] stringByReplacingCharactersInRange:NSMakeRange(0, 2) withString:@""];
        [self updateCountryBtnTitle];
    };
    
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationFullScreen;
    [[[WKNavigationManager shared] topViewController] presentViewController:nav animated:YES completion:nil];
}
// 获取验证码
-(void) sendCode {
    int now = [[NSDate date] timeIntervalSince1970];
    if(now - lastGetCodeTimestamp< 60 ) {
        [self.view showHUDWithHide:[NSString stringWithFormat:LLang(@"发送验证码过于频繁，请在%d秒后重试"),(60 - (now-lastGetCodeTimestamp))]];
        return;
    }
    self.status = CodeStatusGeting;
    [self refreshSendCode];
    __weak typeof(self) weakSelf = self;
    [self.viewModel sendCode:[NSString stringWithFormat:@"00%@",self.country] phone:self.mobileTextField.text].then(^(NSDictionary *resultDic){
        if(resultDic && resultDic[@"exist"] && [resultDic[@"exist"] integerValue] == 1) {
            weakSelf.status = CodeStatusNormal;
            [weakSelf refreshSendCode];
            [WKAlertUtil alert:LLangW(@"手机号已注册,去登录？", weakSelf) buttonsStatement:@[LLangW(@"取消",weakSelf),LLangW(@"去登录",weakSelf)] chooseBlock:^(NSInteger buttonIdx) {
                if(buttonIdx == 1) {
                    [[WKNavigationManager shared] popViewControllerAnimated:YES];
                    return;
                }
            }];
            return;
        }
        [WKApp shared].loginInfo.extra[@"phone"] = weakSelf.mobileTextField.text;
        [WKApp shared].loginInfo.extra[@"zone"] = [NSString stringWithFormat:@"00%@",weakSelf.country];
        lastGetCodeTimestamp = [[NSDate date] timeIntervalSince1970];
        [weakSelf startCountDown]; // 开始倒计时
    }).catch(^(NSError *error){
        [weakSelf.view showHUDWithHide:[WKApp normalizedServerErrorMessage:error.domain]];
        weakSelf.status = CodeStatusNormal;
        [weakSelf refreshSendCode];
    });

}

-(void) startCountDown {
    self.countdownSec = 60.0f; // 60秒倒计时
    self.status = CodeStatusCountdown;
    [self refreshSendCode];
    _codeTimer =
    [NSTimer scheduledTimerWithTimeInterval:1
                                     target:self
                                   selector:@selector(refreshSendCode)
                                   userInfo:nil
                                    repeats:YES];
}

-(void) refreshSendCode {
    if(self.status == CodeStatusNormal) {
        self.getCodeBtn.alpha = 1.0f;
        self.getCodeBtn.enabled = YES;
        [self.getCodeBtn setTitle:LLang(@"获取验证码") forState:UIControlStateNormal];
    }else if(self.status == CodeStatusGeting) {
        self.getCodeBtn.alpha = 0.5f;
        self.getCodeBtn.enabled = NO;
        [self.getCodeBtn setTitle:LLang(@"获取中") forState:UIControlStateNormal];
    }else if(self.status == CodeStatusCountdown) {
        if(self.countdownSec<=1) {
            [_codeTimer invalidate];
            _codeTimer = nil;
            self.status = CodeStatusNormal;
            [self refreshSendCode];
            return;
        }
        self.getCodeBtn.alpha = 0.5f;
        self.getCodeBtn.enabled = NO;
        [_getCodeBtn setTitle:[NSString stringWithFormat:LLang(@"重新发送(%li)"),(long)--self.countdownSec] forState:UIControlStateNormal];
        
    }
    
}

-(void) registerBtnPressed {
    NSString *code = kWKRegisterHideSMSField ? kWKRegisterDefaultSMSCode : self.codeTextField.text;
    NSString *zone = self.country;
    NSString *phone = self.mobileTextField.text;
    NSString *password = self.passwordTextField.text;
    NSString *confirmPassword = self.confirmPasswordTextField.text;
    NSString *inviteCode = self.inviteCodeTextField.text;
    if(!password || [password isEqualToString:@""]) {
        [self.view showHUDWithHide:LLang(@"密码不能为空！")];
        return;
    }
    if(!confirmPassword || [confirmPassword isEqualToString:@""]) {
        [self.view showHUDWithHide:LLang(@"请再次输入登录密码")];
        return;
    }
    if(![password isEqualToString:confirmPassword]) {
        [self.view showHUDWithHide:LLang(@"两次输入的密码不一致")];
        return;
    }
    [self.view showHUD:LLang(@"注册中")];
    __weak typeof(self) weakSelf = self;
    [self.viewModel registerByPhone:[NSString stringWithFormat:@"00%@",zone] phone:phone code:code inviteCode:inviteCode password:password].then(^(WKLoginResp*resp){
        [weakSelf.view hideHud];
        if(!resp.name || [resp.name isEqualToString:@""]) { // 如果没名字就跳到完善注册资料页面
             [WKLoginVM handleLoginData:resp isSave:NO];
            WKRegisterNextVC *vc = [WKRegisterNextVC new];
            [[WKNavigationManager shared] pushViewController:vc animated:YES];
        }else {
             [WKLoginVM handleLoginData:resp isSave:YES];
            
            [[WKApp shared] invoke:WKPOINT_LOGIN_SUCCESS param:nil];
        }
    }).catch(^(NSError *error){
        [weakSelf.view switchHUDError:[WKApp normalizedServerErrorMessage:error.domain]];
    });
}

- (M80AttributedLabel *)privacyLbl {
    if(!_privacyLbl) {
        CGFloat bottom = 0.0f;
        if (@available(iOS 11.0, *)) {
             bottom = [UIApplication sharedApplication].keyWindow.safeAreaInsets.bottom;
        }
        _privacyLbl = [[M80AttributedLabel alloc] init];
        _privacyLbl.delegate = self;
        _privacyLbl.backgroundColor = [UIColor clearColor];
        [_privacyLbl setFont:[UIFont systemFontOfSize:12.0f]];
        [_privacyLbl setTextColor:[WKApp shared].config.tipColor];
        [_privacyLbl appendText:LLang(@"点击“注册”即表示已阅读并同意")];
        NSString *uPTxt = LLang(@"用户协议");
        [_privacyLbl addCustomLink:[WKApp shared].config.userAgreementUrl forRange:NSMakeRange(_privacyLbl.text.length, uPTxt.length)];
        [_privacyLbl appendText:uPTxt];
        [_privacyLbl appendText:@"、"];
        NSString *pPTxt = LLang(@"隐私政策");
        [_privacyLbl addCustomLink:[WKApp shared].config.privacyAgreementUrl forRange:NSMakeRange(_privacyLbl.text.length, pPTxt.length)];
        [_privacyLbl appendText:pPTxt];
        
        [_privacyLbl sizeToFit];
        _privacyLbl.lim_centerX_parent = self.view;
        _privacyLbl.lim_top = WKScreenHeight - ( bottom + 30.0f);
    }
    return _privacyLbl;
}

#pragma mark -- M80AttributedLabelDelegate

- (void)m80AttributedLabel:(M80AttributedLabel *)label clickedOnLink:(id)linkData {
    WKWebViewVC *vc = [WKWebViewVC new];
    vc.url = [NSURL URLWithString:linkData];
    [[WKNavigationManager shared] pushViewController:vc animated:YES];
}

#pragma mark -- 委托
- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string{
    return true;
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    if(_passwordTextField == textField) {
       
    }
    return YES;
}

- (UIToolbar *)numberInputToolbar {
    if (_numberInputToolbar) {
        return _numberInputToolbar;
    }
    UIToolbar *toolbar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, UIScreen.mainScreen.bounds.size.width, 44)];
    UIBarButtonItem *flex = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace
                                                                           target:nil
                                                                           action:nil];
    UIBarButtonItem *done = [[UIBarButtonItem alloc] initWithTitle:LLang(@"完成")
                                                              style:UIBarButtonItemStyleDone
                                                             target:self
                                                             action:@selector(onTapDoneForNumberKeyboard)];
    toolbar.items = @[flex, done];
    _numberInputToolbar = toolbar;
    return _numberInputToolbar;
}

- (void)onTapDoneForNumberKeyboard {
    [self.view endEditing:YES];
}

- (void)textFieldDidEndEditing:(UITextField *)textField {
    if (textField == self.confirmPasswordTextField) {
        NSString *password = self.passwordTextField.text;
        NSString *confirmPassword = self.confirmPasswordTextField.text;
        if (password.length > 0 && confirmPassword.length > 0 && ![password isEqualToString:confirmPassword]) {
            [self.view showHUDWithHide:LLang(@"两次输入的密码不一致")];
        }
    }
}

- (void)dealloc {
    [self unregisterKeyboardNotifications];
    if(self.codeTimer) {
        [self.codeTimer invalidate];
        self.codeTimer = nil;
    }
}

- (void)registerKeyboardNotifications {
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(onKeyboardWillChangeFrame:) name:UIKeyboardWillChangeFrameNotification object:nil];
    [center addObserver:self selector:@selector(onKeyboardWillHide:) name:UIKeyboardWillHideNotification object:nil];
}

- (void)unregisterKeyboardNotifications {
    [NSNotificationCenter.defaultCenter removeObserver:self name:UIKeyboardWillChangeFrameNotification object:nil];
    [NSNotificationCenter.defaultCenter removeObserver:self name:UIKeyboardWillHideNotification object:nil];
}

- (UITextField *)activeInputField {
    if (self.mobileTextField.isFirstResponder) {
        return self.mobileTextField;
    }
    if (!kWKRegisterHideSMSField && self.codeTextField.isFirstResponder) {
        return self.codeTextField;
    }
    if (self.passwordTextField.isFirstResponder) {
        return self.passwordTextField;
    }
    if (self.confirmPasswordTextField.isFirstResponder) {
        return self.confirmPasswordTextField;
    }
    if (self.inviteCodeTextField.isFirstResponder) {
        return self.inviteCodeTextField;
    }
    return nil;
}

- (void)onKeyboardWillChangeFrame:(NSNotification *)notification {
    UITextField *activeField = [self activeInputField];
    if (!activeField) {
        return;
    }
    NSDictionary *userInfo = notification.userInfo;
    NSTimeInterval duration = [userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    UIViewAnimationCurve curve = [userInfo[UIKeyboardAnimationCurveUserInfoKey] integerValue];
    CGRect keyboardFrameScreen = [userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect keyboardFrame = [self.view convertRect:keyboardFrameScreen fromView:nil];
    CGRect inputFrame = [activeField.superview convertRect:activeField.frame toView:self.view];
    CGFloat overlap = CGRectGetMaxY(inputFrame) + 16.0f - CGRectGetMinY(keyboardFrame);
    CGFloat offset = MAX(0.0f, overlap);
    [UIView animateWithDuration:duration delay:0 options:(curve << 16) | UIViewAnimationOptionBeginFromCurrentState animations:^{
        self.view.transform = CGAffineTransformMakeTranslation(0.0f, -offset);
    } completion:nil];
}

- (void)onKeyboardWillHide:(NSNotification *)notification {
    NSDictionary *userInfo = notification.userInfo;
    NSTimeInterval duration = [userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    UIViewAnimationCurve curve = [userInfo[UIKeyboardAnimationCurveUserInfoKey] integerValue];
    [UIView animateWithDuration:duration delay:0 options:(curve << 16) | UIViewAnimationOptionBeginFromCurrentState animations:^{
        self.view.transform = CGAffineTransformIdentity;
    } completion:nil];
}

- (void)applyInviteCodeConfig {
    BOOL inviteOn = WKApp.shared.remoteConfig.inviteCodeSystemOn;
    self.inviteCodeBoxView.hidden = !inviteOn;
    self.inviteCodeBottomLineView.hidden = !inviteOn;
    self.inviteCodeTextField.hidden = !inviteOn;
    self.inviteCodeTextField.placeholder = inviteOn ? LLang(@"邀请码（必填）") : LLang(@"邀请码（选填）");
    UIView *anchorView = inviteOn ? self.inviteCodeBoxView : self.confirmPasswordBoxView;
    [self.registerTopConstraint uninstall];
    [self.registerBtn mas_updateConstraints:^(MASConstraintMaker *make) {
        self.registerTopConstraint = make.top.equalTo(anchorView.mas_bottom).offset(72.0f);
    }];
    [self.view setNeedsLayout];
    [self.view layoutIfNeeded];
}

- (void)setupConstraints {
    [self.bgImgView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.view);
    }];
    [self.titleLbl mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(16.0f);
        make.left.equalTo(self.view).offset(30.0f);
        make.right.equalTo(self.view).offset(-30.0f);
        make.height.mas_equalTo(50.0f);
    }];
    [self.mobileBoxView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.titleLbl.mas_bottom).offset(36.0f);
        make.left.right.equalTo(self.view);
        make.height.mas_equalTo(40.0f);
    }];
    [self.countryBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.mobileBoxView);
        make.centerY.equalTo(self.mobileBoxView);
        make.width.mas_equalTo(70.0f);
        make.height.mas_equalTo(20.0f);
    }];
    [self.downArrowView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(self.mobileBoxView);
        make.right.equalTo(self.countryBtn.mas_right);
        make.width.height.mas_equalTo(12.0f);
    }];
    [self.countrySpliteLineView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.countryBtn.mas_right).offset(10.0f);
        make.centerY.equalTo(self.mobileBoxView);
        make.width.mas_equalTo(1.0f);
        make.height.mas_equalTo(10.0f);
    }];
    [self.mobileTextField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.countrySpliteLineView.mas_right).offset(20.0f);
        make.right.equalTo(self.mobileBoxView).offset(-20.0f);
        make.top.bottom.equalTo(self.mobileBoxView);
    }];
    [self.mobileBottomLineView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.mobileBoxView).offset(20.0f);
        make.right.equalTo(self.mobileBoxView).offset(-20.0f);
        make.bottom.equalTo(self.mobileBoxView);
        make.height.mas_equalTo(1.0f);
    }];

    UIView *passwordTopAnchor = self.mobileBoxView;
    if (!kWKRegisterHideSMSField) {
        [self.codeBoxView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.mobileBoxView.mas_bottom).offset(20.0f);
            make.left.right.equalTo(self.view);
            make.height.mas_equalTo(40.0f);
        }];
        [self.codeLineView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.codeBoxView).offset(20.0f);
            make.right.equalTo(self.codeBoxView).offset(-20.0f);
            make.bottom.equalTo(self.codeBoxView);
            make.height.mas_equalTo(1.0f);
        }];
        [self.codeTextField mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.codeBoxView).offset(20.0f);
            make.top.bottom.equalTo(self.codeBoxView);
            make.right.equalTo(self.getCodeBtn.mas_left).offset(-8.0f);
        }];
        [self.getCodeBtn mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self.codeBoxView).offset(-20.0f);
            make.centerY.equalTo(self.codeBoxView);
            make.width.mas_equalTo(80.0f);
            make.height.mas_equalTo(30.0f);
        }];
        passwordTopAnchor = self.codeBoxView;
    }

    [self.passwordBoxView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(passwordTopAnchor.mas_bottom).offset(20.0f);
        make.left.right.equalTo(self.view);
        make.height.mas_equalTo(40.0f);
    }];
    [self.passwordTextField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.passwordBoxView).offset(20.0f);
        make.top.bottom.equalTo(self.passwordBoxView);
        make.right.equalTo(self.eyeBtn.mas_left);
    }];
    [self.eyeBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.passwordBoxView).offset(-20.0f);
        make.centerY.equalTo(self.passwordBoxView);
        make.width.height.mas_equalTo(32.0f);
    }];
    [self.passwordBottomLineView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.passwordBoxView).offset(20.0f);
        make.right.equalTo(self.passwordBoxView).offset(-20.0f);
        make.bottom.equalTo(self.passwordBoxView);
        make.height.mas_equalTo(1.0f);
    }];

    [self.confirmPasswordBoxView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.passwordBoxView.mas_bottom).offset(20.0f);
        make.left.right.equalTo(self.view);
        make.height.mas_equalTo(40.0f);
    }];
    [self.confirmPasswordTextField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.confirmPasswordBoxView).offset(20.0f);
        make.right.equalTo(self.confirmPasswordBoxView).offset(-20.0f);
        make.top.bottom.equalTo(self.confirmPasswordBoxView);
    }];
    [self.confirmPasswordBottomLineView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.confirmPasswordBoxView).offset(20.0f);
        make.right.equalTo(self.confirmPasswordBoxView).offset(-20.0f);
        make.bottom.equalTo(self.confirmPasswordBoxView);
        make.height.mas_equalTo(1.0f);
    }];

    [self.inviteCodeBoxView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.confirmPasswordBoxView.mas_bottom).offset(20.0f);
        make.left.right.equalTo(self.view);
        make.height.mas_equalTo(40.0f);
    }];
    [self.inviteCodeTextField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.inviteCodeBoxView).offset(20.0f);
        make.right.equalTo(self.inviteCodeBoxView).offset(-20.0f);
        make.top.bottom.equalTo(self.inviteCodeBoxView);
    }];
    [self.inviteCodeBottomLineView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.inviteCodeBoxView).offset(20.0f);
        make.right.equalTo(self.inviteCodeBoxView).offset(-20.0f);
        make.bottom.equalTo(self.inviteCodeBoxView);
        make.height.mas_equalTo(1.0f);
    }];

    [self.registerBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        self.registerTopConstraint = make.top.equalTo(self.inviteCodeBoxView.mas_bottom).offset(72.0f);
        make.left.equalTo(self.view).offset(30.0f);
        make.right.equalTo(self.view).offset(-30.0f);
        make.height.mas_equalTo(40.0f);
    }];
    [self.loginTipLbl mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.registerBtn.mas_bottom).offset(25.0f);
        make.centerX.equalTo(self.view).offset(-20.0f);
    }];
    [self.toLoginBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.loginTipLbl.mas_right);
        make.centerY.equalTo(self.loginTipLbl);
    }];
    [self.privacyLbl mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self.view);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom).offset(-30.0f);
    }];
}

@end
