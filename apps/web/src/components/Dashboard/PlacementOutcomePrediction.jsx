import React, { useState, useEffect, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { predictPlacementOutcome } from '../../api/dashboard';
import { useAuth } from '../../contexts/AuthContext';
import logger from '../../utils/logger';

/**
 * Feature G4: Placement Outcome Prediction
 * Wave 4, Feature 20 of the SQL Features Playbook
 *
 * Statistical estimate of placement likelihood based on
 * CGPA, skills, profile completeness, resume, LinkedIn,
 * and historical placement rates.
 *
 * Design specs:
 * - @ClaimSafety: Must include disclaimer "statistical estimate, not guarantee"
 * - @CopyClarityAuditor: "Placement likelihood" not "Outcome Prediction"
 * - @CTAActionClarityAuditor: Recommendations with potential points
 * - @TrustMarkerAuditor: Show factors that contribute to the score
 * - @EmotionalComfort: Never discouraging — always actionable
 */

const CONFIDENCE_STYLES = {
  High:              { color: '#475569', bg: '#f1f5f9', border: '#e2e8f0' },
  Moderate:          { color: '#475569', bg: '#f8fafc', border: '#e2e8f0' },
  Developing:        { color: '#475569', bg: '#f1f5f9', border: '#cbd5e1' },
  'Needs improvement': { color: '#475569', bg: '#fef2f2', border: '#e2e8f0' },
};

function getGaugeColor(score) {
  if (score >= 70) return '#475569';
  if (score >= 50) return '#475569';
  if (score >= 30) return '#475569';
  return '#475569';
}

export default function PlacementOutcomePrediction() {
  const { user } = useAuth();
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);

  const fetchPrediction = useCallback(async () => {
    if (!user?.id) return;
    setLoading(true);
    try {
      const result = await predictPlacementOutcome(user.id);
      setData(result);
    } catch (err) {
      logger.error('[PlacementOutcomePrediction] Error:', err);
      setData(null);
    } finally {
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    fetchPrediction();
  }, [fetchPrediction]);

  if (loading) {
    return (
      <div className="v3-card" style={{ padding: '20px' }}>
        <div className="skeleton-line" style={{ width: '50%', height: '16px', marginBottom: '16px' }} />
        <div style={{ height: '120px', background: '#f9fafb', borderRadius: '8px' }} />
      </div>
    );
  }

  if (!data || data.error) {
    return null;
  }

  const score = data.prediction_score || 0;
  const confidence = data.confidence_level || 'Needs improvement';
  const factors = data.factors || [];
  const recommendations = data.recommendations || [];
  const style = CONFIDENCE_STYLES[confidence] || CONFIDENCE_STYLES['Needs improvement'];
  const gaugeColor = getGaugeColor(score);

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ marginBottom: '16px' }}>
        <h3 className="v3-card-title" style={{ fontSize: '16px' }}>
          Placement Likelihood
        </h3>
      </div>

      {/* Score gauge */}
      <div style={{
        display: 'flex',
        alignItems: 'center',
        gap: '20px',
        marginBottom: '20px',
      }}>
        <div style={{
          width: '100px',
          height: '100px',
          borderRadius: '50%',
          background: `conic-gradient(${gaugeColor} ${score * 3.6}deg, #e5e7eb ${score * 3.6}deg)`,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          flexShrink: 0,
        }}>
          <div style={{
            width: '76px', height: '76px', borderRadius: '50%',
            background: '#fff', display: 'flex', flexDirection: 'column',
            alignItems: 'center', justifyContent: 'center',
          }}>
            <div style={{ fontSize: '24px', fontWeight: 800, color: gaugeColor }}>
              {score}
            </div>
            <div style={{ fontSize: '10px', color: '#6b7280' }}>out of 100</div>
          </div>
        </div>
        <div style={{ flex: 1 }}>
          <div style={{
            display: 'inline-block',
            padding: '4px 12px',
            borderRadius: '12px',
            background: style.bg,
            border: `1px solid ${style.border}`,
            color: style.color,
            fontSize: '13px',
            fontWeight: 700,
            marginBottom: '8px',
          }}>
            {confidence}
          </div>
          <div style={{ fontSize: '12px', color: '#6b7280' }}>
            Based on your profile, CGPA, skills, and historical placement data
          </div>
        </div>
      </div>

      {/* Contributing factors */}
      {factors.length > 0 && (
        <div style={{ marginBottom: '16px' }}>
          <div style={{ fontSize: '13px', fontWeight: 600, color: '#374151', marginBottom: '8px' }}>
            What's contributing to your score
          </div>
          <div style={{ display: 'flex', flexDirection: 'column', gap: '6px' }}>
            {factors.map((factor, i) => (
              <div key={i} style={{
                display: 'flex', justifyContent: 'space-between', alignItems: 'center',
                padding: '8px 12px', background: '#f9fafb', borderRadius: '6px',
              }}>
                <div>
                  <div style={{ fontSize: '13px', fontWeight: 500, color: '#374151' }}>
                    {factor.factor}
                  </div>
                  <div style={{ fontSize: '11px', color: '#6b7280' }}>
                    {factor.value}
                  </div>
                </div>
                <div style={{ fontSize: '14px', fontWeight: 700, color: '#475569' }}>
                  +{factor.points}
                </div>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* Recommendations */}
      {recommendations.length > 0 && (
        <div style={{ marginBottom: '16px' }}>
          <div style={{ fontSize: '13px', fontWeight: 600, color: '#374151', marginBottom: '8px' }}>
            How to improve your score
          </div>
          <div style={{ display: 'flex', flexDirection: 'column', gap: '6px' }}>
            {recommendations.slice(0, 4).map((rec, i) => (
              <div key={i} style={{
                display: 'flex', justifyContent: 'space-between', alignItems: 'center',
                padding: '8px 12px', background: '#f1f5f9', borderRadius: '6px',
                border: '1px solid #cbd5e1',
              }}>
                <div style={{ fontSize: '13px', color: '#475569', fontWeight: 500 }}>
                  {rec.action}
                </div>
                <div style={{ fontSize: '12px', fontWeight: 700, color: '#475569' }}>
                  +{rec.potential_points} pts
                </div>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* Historical context */}
      <div style={{
        display: 'flex',
        gap: '12px',
        marginBottom: '16px',
        fontSize: '12px',
      }}>
        <div style={{ flex: 1, padding: '8px', background: '#f9fafb', borderRadius: '6px' }}>
          <div style={{ color: '#6b7280' }}>Dept placement rate</div>
          <div style={{ fontWeight: 700, color: '#374151' }}>{data.historical_dept_rate || 0}%</div>
        </div>
        <div style={{ flex: 1, padding: '8px', background: '#f9fafb', borderRadius: '6px' }}>
          <div style={{ color: '#6b7280' }}>Cohort placement rate</div>
          <div style={{ fontWeight: 700, color: '#374151' }}>{data.historical_cohort_rate || 0}%</div>
        </div>
      </div>

      {/* Disclaimer */}
      <div style={{
        padding: '10px 12px',
        background: '#f8fafc',
        borderRadius: '6px',
        fontSize: '11px',
        color: '#334155',
        lineHeight: 1.4,
      }}>
        ⚠ {data.disclaimer}
      </div>

      {recommendations.length > 0 && (
        <Link
          to="/profile"
          style={{
            display: 'block',
            marginTop: '12px',
            textAlign: 'center',
            padding: '10px',
            background: '#475569',
            color: '#fff',
            borderRadius: '8px',
            textDecoration: 'none',
            fontSize: '13px',
            fontWeight: 600,
          }}
        >
          Improve your profile →
        </Link>
      )}
    </div>
  );
}
