#!/usr/bin/env escript

main(_) ->
    %% 1. Find all .org files and sort by date published
    %%    leaving out anything with :draft: in its #+FILETAGS line, and
    %%    anything whose page isn't in git, as its link would be broken.
    %%    The homepage and category pages aren't posts, and every build
    %%    rewrites the category pages, so they would crowd out the posts.
    %%    template.org is the blank that new posts are copied from.
    Tracked = string:lexemes(os:cmd("git ls-files '*.html'"), "\n"),
    Files = [F || F <- filelib:wildcard("*.org"),
                  not lists:member(F, ["index.org", "template.org"]),
                  not is_draft(F),
                  not is_category_page(F),
                  lists:member(filename:rootname(F) ++ ".html", Tracked)],
    
    %% Newest first; the name settles ties so the order never varies
    GitDates = git_dates(),
    Dated = [{published(F, GitDates), F} || F <- Files],
    Sorted = [{F, Date} || {Date, F} <- lists:reverse(lists:sort(Dated))],

    %% 2. Take the last 25 (the most recent ones)
    RecentFiles = lists:sublist(Sorted, 25),
    
    %% 3. Extract metadata from each file
    Items = lists:map(fun({Filename, _}) -> extract_metadata(Filename) end, RecentFiles),
    
    %% 4. Generate and write the RSS
    RSS = generate_rss(Items),
    file:write_file("rss.xml", RSS),
    io:format("Generated rss.xml with ~p items.~n", [length(Items)]).

is_draft(Filename) ->
    {ok, Content} = file:read_file(Filename),
    re:run(Content, "^#\\+FILETAGS:.*:draft:", [multiline, caseless, {capture, none}]) =:= match.

%% category-process.sh gives every page it generates this heading.
is_category_page(Filename) ->
    {ok, Content} = file:read_file(Filename),
    re:run(Content, "^\\* Posts tagged with", [multiline, {capture, none}]) =:= match.

%% When a post was published, as "YYYY-MM-DD HH:MM": the earliest of its
%% :PUBDATE:s, its #+DATE: and the first commit of its .org or .html.
%% 2026-03-12 is ignored: that day every existing post was stamped with it,
%% and template.org still hands it to new ones.
published(Filename, GitDates) ->
    {ok, Content} = file:read_file(Filename),
    Pattern = "^[ \\t]*(?::PUBDATE:|#\\+DATE:)[ \\t]*[\\[<]?"
              "(\\d{4}-\\d\\d-\\d\\d)(?: \\w{3})?(?: (\\d\\d:\\d\\d))?",
    Written = case re:run(Content, Pattern,
                          [multiline, caseless, global, {capture, [1, 2], list}]) of
        {match, Matches} ->
            [string:trim(Day ++ " " ++ Time) || [Day, Time] <- Matches,
                                                Day =/= "2026-03-12"];
        nomatch -> []
    end,
    Html = filename:rootname(Filename) ++ ".html",
    Committed = [maps:get(F, GitDates) || F <- [Filename, Html],
                                          maps:is_key(F, GitDates)],
    case Written ++ Committed of
        [] -> "9999";                   % added but never committed: newest
        Dates -> lists:min(Dates)
    end.

%% Map of file name to the date of the first commit that added it. A renamed
%% file keeps the date it had under its old name.
git_dates() ->
    Log = os:cmd("git log --reverse -M90% -l0 --diff-filter=AR --name-status "
                 "--date=format:'%Y-%m-%d %H:%M' --format='@%cd' "
                 "-- '*.org' '*.html' '*.md'"),
    {_, Dates} = lists:foldl(fun git_date/2, {"", #{}}, string:lexemes(Log, "\n")),
    Dates.

git_date([$@ | Date], {_, Dates}) ->
    {Date, Dates};
git_date(Line, {Date, Dates}) ->
    {File, Added} = case string:lexemes(Line, "\t") of
        ["A", F] -> {F, Date};
        [_Renamed, Old, New] -> {New, maps:get(Old, Dates, Date)}
    end,
    {Date, maps:update_with(File, fun(D) -> min(D, Added) end, Added, Dates)}.

extract_metadata(Filename) ->
    {ok, Content} = file:read_file(Filename),
    
    %% Extract Title: #+TITLE: Some Title
    Title = case re:run(Content, "^#\\+TITLE:\\s*(.*)$", [multiline, {capture, [1], list}]) of
        {match, [T]} -> T;
        nomatch -> Filename
    end,
    
    %% Extract Description: content="..."
    Desc = case re:run(Content, "content=\"([^\"]*)\"", [{capture, [1], list}]) of
        {match, [D]} -> D;
        nomatch -> ""
    end,
    
    %% Construct Link: filename.org -> filename.html
    Link = filename:rootname(Filename) ++ ".html",
    
    {Title, Link, Desc}.

generate_rss(Items) ->
    Header = "<?xml version=\"1.0\" encoding=\"UTF-8\" ?>\n"
             "<rss version=\"2.0\">\n"
             "<channel>\n"
             "<title>Wade Mealing - Erlang | Infosec | Human</title>\n"
             "<link>https://wmealing.bluegum.systems</link>\n"
             "<description>RSS generated via Erlang</description>\n",
    Footer = "</channel>\n</rss>",
    ItemXML = lists:map(fun item_to_xml/1, Items),
    unicode:characters_to_binary([Header, ItemXML, Footer]).

item_to_xml({Title, Link, Desc}) ->
    io_lib:format(
        "<item>\n"
        "<title>~ts</title>\n"
        "<link>https://wmealing.bluegum.systems/~ts</link>\n"
        "<description>~ts</description>\n"
        "</item>\n", [escape_xml(Title), Link, escape_xml(Desc)]).

%% Titles and descriptions are arbitrary prose lifted out of the .org
%% files, and that prose regularly contains <, > and &.  Emitting it raw
%% produced a malformed feed: a post mentioning <:component> aborted XML
%% parsing, hiding every item after it from readers.
escape_xml(Text) ->
    lists:flatmap(
      fun ($&) -> "&amp;";
          ($<) -> "&lt;";
          ($>) -> "&gt;";
          ($") -> "&quot;";
          ($\') -> "&apos;";
          (C)  -> [C]
      end, Text).
