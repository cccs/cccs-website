#!/usr/bin/env ruby
# encoding: utf-8

require 'rubygems'
require 'bundler/setup'

require 'yaml'
require 'date'
require 'time'
require 'open-uri'
require 'feedjira'


def getBlogroll(blogroll_file)
  blogroll_raw = YAML.safe_load_file(blogroll_file, permitted_classes: [Date, DateTime, Time])
  blogroll = { }
  blogroll_raw['blogroll'].each { |blog| blogroll[blog['feed']]=blog['user'] }
  blogroll
end


blogroll_file = ARGV[0]
blogposts_file = ARGV[1]

# Read existing data
blogposts = if File.exist?(blogposts_file)
              YAML.safe_load_file(blogposts_file, permitted_classes: [Date, DateTime, Time])
            else
              { }
            end
if !blogposts['blogposts']
  blogposts['blogposts'] = []
end
blogroll = getBlogroll(blogroll_file)

# Build list for detecting duplicates
posturls = blogposts['blogposts'].map { |post| post['url'] }

# Read feed
#feeds = blogroll.keys.map { |url| Feedjira::Feed.fetch_and_parse(url) }

# Read feeds, add feed data
blogroll.keys.each do |url|
  begin
    f = Feedjira.parse(URI.open(url, &:read))
    f.entries.each do |posting|
      if !posturls.include?(posting.url)
        postdata = { }
        postdata['user'] = blogroll[url]
        postdata['date'] = posting.published
        postdata['title'] = posting.title
        postdata['url'] = posting.url
        blogposts['blogposts'] << postdata
      end
    end
  rescue StandardError => err
    puts "Unable to parse #{url}: #{err}"
  end
end


# Sort, limit list
blogposts['blogposts'].sort! do |a,b|
  if (b['date'] <=> a['date'])==0
    b['url'] <=> a['url']
  else
    b['date'] <=> a['date']
  end
end
blogposts['blogposts'] = blogposts['blogposts'][0..19]
blogposts['kind'] = 'page'

# Output
File.open(blogposts_file, 'w+') {|f| f.write(blogposts.to_yaml) }

