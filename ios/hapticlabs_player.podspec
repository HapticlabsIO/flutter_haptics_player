#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint hapticlabs_player.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'hapticlabs_player'
  s.version          = '0.1.0'
  s.summary          = 'The Hapticlabs Player Flutter plugin allows to play custom haptics across Android, iOS and more.'
  s.description      = <<-DESC
A plugin that allows playing haptics designed with Hapticlabs Studio, AHAP files, and predefined haptic effects.
                       DESC
  s.homepage         = 'http://www.hapticlabs.io'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Hapticlabs' => 'michael@hapticlabs.io' }
  s.source           = { :path => '.' }
  s.source_files = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform = :ios, '15.6'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'

  s.dependency 'HapticlabsPlayer', '~> 0.2.2'

  # If your plugin requires a privacy manifest, for example if it uses any
  # required reason APIs, update the PrivacyInfo.xcprivacy file to describe your
  # plugin's privacy impact, and then uncomment this line. For more information,
  # see https://developer.apple.com/documentation/bundleresources/privacy_manifest_files
  # s.resource_bundles = {'hapticlabs_player_privacy' => ['Resources/PrivacyInfo.xcprivacy']}
end
