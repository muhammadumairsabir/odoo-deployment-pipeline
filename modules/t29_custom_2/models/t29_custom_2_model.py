from odoo import api, fields, models

class ResPartner(models.Model):
    _inherit = 'res.partner'

    sla_score = fields.Float(string='SLA Score', compute='_compute_sla_score', store=True)

    @api.depends('priority_weight')
    def _compute_sla_score(self):
        for rec in self:
            # Example: higher priority yields tighter SLA (higher score)
            rec.sla_score = float(rec.priority_weight) * 1.5
