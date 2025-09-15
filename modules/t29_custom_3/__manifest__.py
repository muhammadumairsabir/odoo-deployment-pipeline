{
    "name": "t29_custom_3",
    "version": "16.0.1.0.0",
    "summary": "Marks VIPs based on SLA score threshold.",
    "description": "Adds computed VIP flag and a server action to mark customers as VIPs.",
    "author": "Muhammad Umair Sabir",
    "category": "Tools",
    "license": "LGPL-3",
    "depends": ["t29_custom_1", "t29_custom_2"],
    "data": ["security/ir.model.access.csv", "views/t29_custom_3_views.xml"],
    "application": False,
    "installable": True,
}
