# Switches ONLY the Runner target to manual signing (Pods keep their defaults).
# Usage: TEAM_ID=... PROFILE_NAME=... SIGN_IDENTITY="Apple Distribution" ruby scripts/ios_set_manual_signing.rb
require 'xcodeproj'

project = Xcodeproj::Project.open('ios/Runner.xcodeproj')
target = project.targets.find { |t| t.name == 'Runner' } or abort('Runner target not found')

target.build_configurations.each do |config|
  s = config.build_settings
  s['CODE_SIGN_STYLE'] = 'Manual'
  s['DEVELOPMENT_TEAM'] = ENV.fetch('TEAM_ID')
  s['PROVISIONING_PROFILE_SPECIFIER'] = ENV.fetch('PROFILE_NAME')
  s['CODE_SIGN_IDENTITY'] = ENV.fetch('SIGN_IDENTITY', 'Apple Distribution')
  s['PRODUCT_BUNDLE_IDENTIFIER'] = ENV['BUNDLE_ID'] if ENV['BUNDLE_ID']
end
project.save
puts 'Runner target switched to manual signing'
