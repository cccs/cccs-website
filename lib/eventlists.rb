def expand_event_list(itemId, defaultTitle = nil, skipIfDatePresent = false)
  if @items[itemId][:events]
    @items[itemId][:events].each_with_index do |event,n|
      if (!skipIfDatePresent || !@items.any?{ |i| conv_tz(i[:startdate])==conv_tz(event[:startdate]) })
        metadata = {
          :title => defaultTitle,
          :public => true
        }
        metadata.merge!(event)
        metadata[:kind]='event'
        @items.create("<%= render 'event_body' %>", metadata, Nanoc::Identifier.new("#{itemId}#{n}/", type: :legacy))
      end
    end
  end
end

