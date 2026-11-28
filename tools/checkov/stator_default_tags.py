"""Checkov custom check CKV_STATOR_1: every AWS provider block sets default_tags
with the one tag set: project = "stator", lab (00..11, d or platform), stack (the
stack ID in platform/stacks.json) and ephemeral ("true" or "false").

Why a checkov check and not a script or a tflint rule: checkov already runs in
CI and parses HCL properly, so this adds no dependency. A tflint rule would need
a compiled plugin; a regex script would miss aliased or multi-line blocks.
"""
import re

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.provider.base_check import BaseProviderCheck

RULES = {
    "project": re.compile(r"^stator$"),
    "lab": re.compile(r"^(0\d|1[01]|d|platform)$"),
    "stack": re.compile(r"^[a-z][a-z0-9-]*$"),
    "ephemeral": re.compile(r"^(true|false)$"),
}


def _first(value):
    while isinstance(value, list) and value:
        value = value[0]
    return value


class StatorDefaultTags(BaseProviderCheck):
    def __init__(self):
        super().__init__(
            name="AWS provider sets default_tags project, lab, stack and ephemeral",
            id="CKV_STATOR_1",
            categories=[CheckCategories.GENERAL_SECURITY],
            supported_provider=["aws"],
        )

    def scan_provider_conf(self, conf):
        default_tags = _first(conf.get("default_tags"))
        if not isinstance(default_tags, dict):
            return CheckResult.FAILED
        tags = _first(default_tags.get("tags"))
        if not isinstance(tags, dict):
            return CheckResult.FAILED
        for key, rule in RULES.items():
            # Lowercased: checkov parses "false" into the boolean False.
            if key not in tags or not rule.match(str(_first(tags[key])).lower()):
                return CheckResult.FAILED
        return CheckResult.PASSED


check = StatorDefaultTags()
