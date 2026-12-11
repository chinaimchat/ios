//
//  UIImageView+WK.m
//  WuKongBase
//
//  Created by tt on 2021/10/14.
//

#import "UIImageView+WK.h"
#import <SDWebImage/SDWebImage.h>
#import <AFNetworking/AFNetworking.h>
@implementation UIImageView (WK)

- (void)lim_setImageWithURL:(NSURL *)url {
    [self sd_setImageWithURL:url placeholderImage:nil options:0 progress:nil completed:nil];
}

- (void)lim_setImageWithURL:(NSURL *)url completed:(SDExternalCompletionBlock)completed{
    [self sd_setImageWithURL:url placeholderImage:nil options:0 progress:nil completed:completed];
}

- (void)lim_setImageWithURL:(NSURL *)url context:(SDWebImageContext*)context completed:(SDExternalCompletionBlock)completed{
    [self sd_setImageWithURL:url placeholderImage:nil options:0 context:context progress:nil completed:completed];
}

- (void)lim_setImageWithURL:(NSURL *)url context:(SDWebImageContext*)context {
    [self sd_setImageWithURL:url placeholderImage:nil options:0 context:context];
}

- (void)lim_setImageWithURL:(NSURL *)url options:( SDWebImageOptions)options context:(SDWebImageContext*)context completed:(SDExternalCompletionBlock)completed {
    [self sd_setImageWithURL:url placeholderImage:nil options:options context:context progress:nil completed:completed];
}


- (void)lim_setImageWithURL:(NSURL *)url placeholderImage:(UIImage*)placeholderImage {
    
    [self sd_setImageWithURL:url placeholderImage:placeholderImage options:0];
}

- (void)lim_setImageWithURL:(NSURL *)url placeholderImage:(UIImage*)placeholderImage options:(SDWebImageOptions)options context:(SDWebImageContext*)context{
    [self sd_setImageWithURL:url placeholderImage:placeholderImage options:options context:context];
}



@end
