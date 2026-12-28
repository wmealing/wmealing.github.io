all:
	# Built from the files in the repo rather than crawled: a depth-limited
	# crawl kept dropping pages more than two clicks from the homepage.
	# See generate-sitemap.sh for what is included.
	bash generate-sitemap.sh
	escript generate-rss.escript

# Build everything, commit and push: make publish m="Commit message"
publish:
	@bash publish.sh "$$m"

.PHONY: all publish
