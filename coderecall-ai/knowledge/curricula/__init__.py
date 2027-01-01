"""Registry of all 9 CodeRecall hierarchical programming curricula."""

from __future__ import annotations

from ..schema import Language, validate_knowledge_graph
from .dart_flutter_curriculum import build_dart_language, build_flutter_language
from .java_curriculum import build_java_language
from .javascript_curriculum import build_javascript_language
from .react_node_mongo_curriculum import (
    build_mongodb_language,
    build_nodejs_language,
    build_react_language,
)
from .web_curriculum import build_css_language, build_html_language


def build_all_languages() -> list[Language]:
    """Build and validate all 9 hierarchical language trees."""
    languages = [
        build_java_language(),
        build_javascript_language(),
        build_html_language(),
        build_css_language(),
        build_react_language(),
        build_nodejs_language(),
        build_mongodb_language(),
        build_dart_language(),
        build_flutter_language(),
    ]
    validate_knowledge_graph(languages)
    return languages
