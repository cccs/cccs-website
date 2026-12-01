def datalink(filename, title)
  "<a href=\"#{@config[:data_dir]}#{item_path(@item)}#{filename}\">#{title}</a>"
end
