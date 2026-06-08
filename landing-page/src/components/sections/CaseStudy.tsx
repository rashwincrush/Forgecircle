import { Download, TrendingUp, Users, Award } from 'lucide-react'

export default function CaseStudy() {
  return (
    <section className="py-20 bg-white">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-16">
          <h2 className="text-3xl sm:text-4xl font-bold text-gray-900 mb-4">
            Proven at a Launch Partner Institution - 40% Engagement Increase
          </h2>
          <p className="text-xl text-gray-600 max-w-3xl mx-auto">
            See how Forgecircle transformed a fragmented alumni community into a unified network.
          </p>
        </div>

        <div className="grid lg:grid-cols-2 gap-12 items-start">
          {/* Left Side - Launch Partner Info */}
          <div className="space-y-8">
            <div className="bg-gradient-to-br from-blue-50 to-blue-100 p-8 rounded-xl">
              <h3 className="text-2xl font-bold text-blue-900 mb-4">Launch Partner Institution</h3>
              <p className="text-gray-700 mb-4">
                A premier multi-disciplinary university with 15,000+ alumni across multiple cities and countries.
              </p>
              <div className="aspect-video bg-gradient-to-br from-blue-200 to-blue-300 rounded-lg flex items-center justify-center">
                <div className="text-center">
                  <div className="text-5xl mb-2">🎓</div>
                  <p className="text-blue-800 font-semibold">University Campus</p>
                </div>
              </div>
            </div>

            <div className="grid grid-cols-2 gap-4">
              <div className="bg-green-50 p-6 rounded-lg border border-green-200">
                <TrendingUp className="w-8 h-8 text-green-600 mb-2" />
                <div className="text-2xl font-bold text-green-700">40%</div>
                <p className="text-sm text-gray-600">Engagement Increase</p>
              </div>
              <div className="bg-blue-50 p-6 rounded-lg border border-blue-200">
                <Users className="w-8 h-8 text-blue-600 mb-2" />
                <div className="text-2xl font-bold text-blue-700">3.2x</div>
                <p className="text-sm text-gray-600">Job Placements</p>
              </div>
              <div className="bg-purple-50 p-6 rounded-lg border border-purple-200">
                <Award className="w-8 h-8 text-purple-600 mb-2" />
                <div className="text-2xl font-bold text-purple-700">180%</div>
                <p className="text-sm text-gray-600">Mentorship Growth</p>
              </div>
              <div className="bg-yellow-50 p-6 rounded-lg border border-yellow-200">
                <div className="text-2xl font-bold text-yellow-700">45+</div>
                <p className="text-sm text-gray-600">Events per Year</p>
              </div>
            </div>
          </div>

          {/* Right Side - Challenge, Solution, Results */}
          <div className="space-y-8">
            <div className="bg-red-50 p-6 rounded-xl border border-red-200">
              <h4 className="text-xl font-bold text-red-800 mb-3">The Challenge</h4>
              <p className="text-gray-700">
                50,000 alumni spread across 15 cities, using 8 different systems. No unified platform, fragmented communication, and missed opportunities for engagement, placements, and donations.
              </p>
            </div>

            <div className="bg-blue-50 p-6 rounded-xl border border-blue-200">
              <h4 className="text-xl font-bold text-blue-800 mb-3">The Solution</h4>
              <p className="text-gray-700">
                Implemented Forgecircle as a single, unified platform. Migrated all alumni data, launched regional chapters, integrated job portal and mentorship programs, and provided admin dashboard for real-time insights.
              </p>
            </div>

            <div className="bg-green-50 p-6 rounded-xl border border-green-200">
              <h4 className="text-xl font-bold text-green-800 mb-3">The Results</h4>
              <ul className="space-y-2 text-gray-700">
                <li>• 40% increase in overall alumni engagement</li>
                <li>• 3.2x improvement in student job placements</li>
                <li>• 180% growth in mentorship program participation</li>
                <li>• Significant increase in alumni giving and donations</li>
                <li>• 45+ events annually with 80%+ attendance</li>
              </ul>
            </div>

            {/* Testimonials */}
            <div className="space-y-4">
              <div className="bg-gray-50 p-6 rounded-lg border-l-4 border-blue-500">
                <p className="text-gray-700 italic mb-3">
                  "For the first time, we can see our global alumni community as one network. Forgecircle has transformed how we engage with our alumni."
                </p>
                <p className="font-semibold text-gray-900">— University Registrar</p>
              </div>
              <div className="bg-gray-50 p-6 rounded-lg border-l-4 border-green-500">
                <p className="text-gray-700 italic mb-3">
                  "Our mentees now connect with experienced mentors instantly, regardless of geography. The platform has opened doors we never knew existed."
                </p>
                <p className="font-semibold text-gray-900">— Director of Career Services</p>
              </div>
            </div>

            <button className="w-full inline-flex items-center justify-center px-8 py-4 bg-blue-900 text-white font-semibold rounded-lg hover:bg-blue-800 transition-all">
              <Download className="w-5 h-5 mr-2" />
              Download Full Case Study
            </button>
          </div>
        </div>
      </div>
    </section>
  )
}
