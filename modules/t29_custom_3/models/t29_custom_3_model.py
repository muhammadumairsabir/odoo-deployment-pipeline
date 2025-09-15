from odoo import api, fields, models

class ResPartner(models.Model):
    _inherit = 'res.partner'

    is_vip = fields.Boolean(string='VIP', compute='_compute_is_vip', store=True)

    @api.depends('sla_score')
    def _compute_is_vip(self):
        for rec in self:
            rec.is_vip = (rec.sla_score or 0) >= 10.0
