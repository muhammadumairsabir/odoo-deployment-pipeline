from odoo import api, fields, models

class ResPartner(models.Model):
    _inherit = 'res.partner'

    priority_level = fields.Selection(
        [('low', 'Low'), ('medium', 'Medium'), ('high', 'High')],
        string='Priority Level',
        default='low',
        help='Customer priority for support routing.'
    )
    notes_internal = fields.Text(string='Internal Notes')

    @api.depends('priority_level')
    def _compute_priority_weight(self):
        mapping = {'low': 1, 'medium': 5, 'high': 10}
        for rec in self:
            rec.priority_weight = mapping.get(rec.priority_level or 'low', 1)

    priority_weight = fields.Integer(string='Priority Weight', compute='_compute_priority_weight', store=True)