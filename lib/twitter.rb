# encoding: utf-8

require 'time'

module Nanoc::DataSources::Contrib

  # Fetch data from downloaded twitter csv file
  class Twitter < Nanoc::DataSource
    identifier :twitter_file

    def items
      @items ||= begin
        require 'csv'

        if @config[:twitter_file].nil?
          raise 'Cannot read Twitter data: data source configuration has no twitter_file'
        end

        # Get data
        if ! File.exist?(@config[:twitter_file])
          return []
        end

        # Convert to items
        @items = []
        CSV.foreach(@config[:twitter_file]) do |row|
          # Get data
          content = row[3]
          attributes = {
            :kind        => 'twitter',
            :id          => row[0],
            :date        => Time.parse(row[1]),
            :nick        => row[2],
            :url         => "https://twitter.com/#{row[2]}/status/#{row[0]}"
          }
          identifier = "/_twitter/#{row[0]}/"
          # Build item
          @items += [ new_item(content, attributes, Nanoc::Identifier.new(identifier, type: :legacy)) ]
        end
        @items
      end
    end

  end

end
